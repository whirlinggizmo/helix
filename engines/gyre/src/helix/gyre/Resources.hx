package helix.gyre;

import haxe.io.Bytes;
import helix.formats.text.Utf8Text;
import helix.geometry.MeshData;
import helix.log.Log;
import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.fonts.FontData;
import helix.services.images.ImageData;
import helix.services.models.ModelData;
import helix.services.shaders.Shader;

/** Provides an application's resources: those loaded from its assets (a model's data, animations, images, sounds, fonts, text and
	sprite sheets), and those created in code (meshes, images, sounds, sprite sheets, surface shaders and materials).

	An asset is a file the application ships. A resource is reusable data, loaded or created in code, shared through a handle and
	counted by its users. An object, such as a node or an audio player, is the application's own, and uses resources. A glTF file is an
	asset, the meshes, textures and materials read from it are resources, and each `Model3d` placed in a scene is an object.

	Each kind of resource is read by its own load call, and the code that reads a kind is included in an application only when it calls
	that kind's load: `loadModelData` alone includes the glTF and OBJ readers, `loadFontData` alone the font rasterizer,
	`loadSpriteSheet` alone Aseprite's reader, and `loadTileMapData` alone Tiled's.

	Each resource is retained here and referred to by a `ResourceHandle`, returned at once by a request. A node, a material or a skin is
	assigned the handle, and doesn't draw the resource until the resource is ready. A model's meshes and an image aren't drawn while
	they load. An image whose load failed is drawn solid magenta, so the failure stands out. An application works with handles, and the
	objects have the properties it reads. A resource requested during `Scene.preload` is ready before that scene's `enter` is called.

	There is one resource for each path. A second request for the same path returns the same handle, and the file isn't loaded
	again. A resource created in code is retained in the same way, without a path (`createMeshData`, `createImageData`, `createAudioData`,
	`createShader`, `createMaterial3d`, `cloneMaterial3d`, `createSpriteSheet`). Every resource is counted alike. The scene whose code
	requests or creates it retains it, and so does each object it is assigned to: a model, a part, a sprite, a UI node, an audio player,
	a material using a texture or a shader, or a sprite sheet using its image. It is released with its last use, and its copy on the GPU with it. A material's own uses of its texture
	and its shader end when it is released. A request or a creation is the current scene's, wherever it is issued: in `preload`, `enter`
	or `update`. A resource requested or created before the first scene's `preload` is retained while the application runs. On a scene
	change, the next scene's requests are issued before the current scene's uses end, so a resource both scenes request isn't loaded
	again. A scene's use of a resource created in code ends early with `release`. A resource is replaced on an object by assigning
	another handle (`model.meshes[0].meshHandle = other`).

	A failed load is logged with the asset's path and the reason, and the handle doesn't refer to any data.

	A changed asset is loaded again once the assets are notified of the change (`Assets.notifyChanged`, which a page's development
	build calls), and its handle refers to the new data from the start of the next frame, so every object that uses it displays the new
	contents. The old data is retained when the new fails to load. A failed asset that is changed and then loads becomes ready. The
	requested file is watched, and the images a model's file names. A change of another file that a glTF, OBJ or BMFont file names, such as its
	buffer or a page, isn't detected. A tile map's tilesets' files and its images are watched with it. A stream isn't loaded again. */
class Resources {
	// The glyphs a font is rasterized with: printable ASCII and Latin-1's.
	static final CODEPOINTS = [for (c in 32...127) c].concat([for (c in 0xA0...0x100) c]);

	/** Gets the count of resources requested that aren't ready yet and haven't failed. */
	public var pendingCount(default, null):Int = 0;

	// The application whose parts a load installs: the assets, the images, the fonts, the models or the audio.
	final owner:Application;
	// The resources loaded from a path, by kind and key.
	final shared = new Map<String, ResourceEntry>();
	// The resources created in code, by the data each was created with.
	final created = new haxe.ds.ObjectMap<{}, ResourceEntry>();
	// Every resource retained, for dispose.
	final entries:Array<ResourceEntry> = [];
	// The scenes whose requests are open, oldest first: a request is the last one's.
	final scenes:Array<Int> = [];
	// The resources each open scene requested.
	final requested = new Map<Int, Array<ResourceEntry>>();
	var nextScene = 1;
	// The scene whose requests a request is, by its number, or 0 for the last scene whose requests began. The engine sets it around
	// each scene's calls, so the current scene's requests remain its own while the next scene's preload is waited for.
	@:allow(helix.gyre)
	var requesting = 0;
	// What waits for other resources to be ready, called at each poll until it removes itself: a merged model's data (ModelMerge).
	@:allow(helix.gyre)
	final waiting:Array<Void->Void> = [];
	// Changed assets loaded again, applied at the next poll.
	final arrived:Array<{entry:ResourceEntry, resource:Any}> = [];

	// Called once a resource is released, its handle invalid from then on, with the data before it is released through its service: the
	// renderer releases its copy on the GPU.
	@:allow(helix.gyre)
	final releaseListeners:Array<(handle:ResourceHandle<Dynamic>, resource:Null<Any>) -> Void> = [];

	// Called at a poll once a changed asset's new data has replaced the old, with the old data before it is released through its
	// service: the renderer replaces its copy on the GPU.
	@:allow(helix.gyre)
	final replaceListeners:Array<(handle:ResourceHandle<Dynamic>, old:Null<Any>) -> Void> = [];

	// Created by the application, which constructs and polls the services each load requires.

	@:allow(helix.gyre)
	function new(owner:Application) {
		this.owner = owner;
	}

	/** Requests a model's data from a glTF (`.gltf` or `.glb`) or OBJ (`.obj`) asset: its meshes, textures, skeleton and animations,
		shared by every `Model3d` created with it.

		An image in a file of its own is shared by every model whose file names it: it is read once and has one copy on the GPU. Models that use the
		same images are smaller as `.gltf` files than as `.glb` files that each contain a copy.

		@param path  The asset's path, relative to the application's directory.
		@return  The model's data's handle.
		@throws String  Another extension. */
	public function loadModelData(path:String):ResourceHandle<ModelData> {
		var gltf = switch extension(path) {
			case "gltf" | "glb": true;
			case "obj": false;
			case _: throw 'resources: loadModelData reads a .gltf, .glb or .obj asset, not $path';
		}
		var models = owner.useModels();
		installModelParts();
		var images = modelImages.load;
		var handle = 0;
		// The data's meshes and materials are registered as it first arrives. Data loaded again replaces them at the poll that applies
		// it (installModelParts).
		var arrived = (data:ModelData, delivered:Any->Void) -> {
			if (ResourceTable.isReleased(handle)) {
				ModelParts.discard(this, data);
				return;
			}
			// The parts marked -noimp left out first (Model3d's suffixes).
			ModelParts.leaveOutUnimported(data);
			if (!ResourceTable.entryOf(handle).ready)
				ModelParts.register(this, data);
			delivered(data);
		};
		handle = request('model $path', path,
			(delivered,
					failed) -> gltf ? models.loadGltf(path, data -> arrived(data, delivered), failed,
					images) : models.loadObj(path, data -> arrived(data, delivered), failed, images),
			model -> {
				// A registered data's images are resources of their own, disposed as their last use ends.
				if (!ModelParts.unregister(this, model))
					(model : ModelData).dispose();
			}, true);
		return new ResourceHandle(handle);
	}

	// The images the models' files name, shared by path, created by the first loadModelData. Without an initial value, so an application
	// without models doesn't set it.
	@:allow(helix.gyre)
	var modelImages:Null<ModelImages>;

	// Whether the replace listener of the models' data is added.
	var modelPartsInstalled = false;

	// Adds the replace listener of the models' data, by the first loadModelData: data loaded again replaces the old data's meshes and
	// materials in place under their handles.
	function installModelParts():Void {
		if (modelPartsInstalled)
			return;
		modelPartsInstalled = true;
		modelImages = new ModelImages(this, owner.useImages(), (path, changed) -> owner.useAssets().watch(path, _ -> changed()));
		releaseListeners.push((handle, _) -> modelImages.forget(handle.toInt()));
		replaceListeners.push((handle, old) -> {
			var data:Null<ModelData> = old != null && ModelParts.byData.exists(old) ? old : null;
			if (data != null)
				ModelParts.replace(this, data, handle.resource);
		});
	}

	/** Requests the animations of a glTF asset (`.gltf` or `.glb`), to be played by a model created from another asset
		(`AnimationLibrary.addAnimations`).

		@param path  The asset's path, relative to the application's directory.
		@return  The animations.
		@throws String  Another extension. */
	public function loadAnimationData(path:String):ResourceHandle<AnimationData> {
		switch extension(path) {
			case "gltf" | "glb":
			case _:
				throw 'resources: loadAnimationData reads a .gltf or .glb asset, not $path';
		}
		// The images the file names are left out. Those it contains are decoded with it, and released once its animations are retained.
		var models = owner.useModels();
		return new ResourceHandle(request('animations $path', path, (delivered, failed) -> models.loadGltf(path, model -> {
			var skeleton = model.skeleton;
			var animations = new AnimationData(model.animations, skeleton == null ? [] : [for (bone in skeleton.bones) bone.name]);
			model.dispose();
			delivered(animations);
		}, failed, (_, loaded, _) -> {
			loaded(null);
			() -> {};
		}), _ -> {}, true));
	}

	/** Requests a sound from a WAV, Ogg Vorbis, MP3 or FLAC asset, decoded whole.

		@param path  The asset's path, relative to the application's directory.
		@return  The sound's data. */
	public function loadAudioData(path:String):ResourceHandle<AudioData> {
		var audio = owner.useAudio();
		return new ResourceHandle(request('audio $path', path, (delivered, failed) -> audio.load(path, delivered, failed),
			data -> audio.unload((data : AudioData)), true));
	}

	/** Requests a sound that is streamed from its asset as it plays, for music. A stream isn't shared: each request returns a stream
		of its own.

		@param path  The asset's path, relative to the application's directory.
		@return  The stream. */
	public function loadAudioStream(path:String):ResourceHandle<AudioStream> {
		var audio = owner.useAudio();
		var entry = new ResourceEntry(path, null, (delivered, failed) -> audio.stream(path, delivered, failed),
			stream -> audio.unloadStream((stream : AudioStream)));
		add(entry);
		attribute(entry);
		return new ResourceHandle(entry.handle);
	}

	/** Requests an image from a PNG, JPEG, BMP, TGA or GIF asset (its first frame), uploaded as a texture.

		@param path  The asset's path, relative to the application's directory.
		@return  The image. */
	public function loadImageData(path:String):ResourceHandle<ImageData> {
		var images = owner.useImages();
		return new ResourceHandle(request('image $path', path, (delivered, failed) -> images.load(path, delivered, failed), _ -> {}, true));
	}

	/** Requests a font from a TrueType or OpenType asset, rasterized as the application runs. Its text is sharp at any size
		(`UiLabel.size`, `Text2d.size`) and in a window of any size, so one is loaded for each typeface. There is one resource for each path and size. The first call includes the platform's font rasterizer in the application. A font baked ahead (`loadBmFontData`)
		doesn't.

		The glyphs rasterized are printable ASCII (U+0020 to U+007E) and Latin-1's (U+00A0 to U+00FF).

		@param path  The asset's path, relative to the application's directory.
		@param size  The height of a line of text whose own size isn't set, from the font's ascent to its descent, in design pixels.
		@return  The font. */
	public function loadFontData(path:String, size:Int):ResourceHandle<FontData> {
		var text = helix.gyre.renderer.SharpText.use(owner);
		return new ResourceHandle(request('font $size $path', path, (delivered, failed) -> text.load(path, size, CODEPOINTS, delivered, failed), _ -> {},
			true));
	}

	/** Requests a font baked ahead into a BMFont: its `.fnt` in the text format, and its pages, PNG images the `.fnt` names beside it.
		The glyphs are read as they were baked, so the application doesn't include a font rasterizer. A TrueType or OpenType font is
		baked so as the application builds, by `helix.services.tools.FontBaker.bake`.

		The font's size is the `.fnt`'s line height, and its ascent the `.fnt`'s base. A page that is gray and opaque everywhere is read
		as coverage, white with the gray as alpha. A `.fnt` with a distance field of type sdf and range 4 (as `BmFontFile` reads one) is
		read as signed distances (`FontKind.Distance`). Another distance field (psdf, msdf, mtsdf, or another range) fails to load, its
		type or range logged. Only the `.fnt` is watched: a changed page isn't detected.

		@param path  The `.fnt` asset's path, relative to the application's directory.
		@return  The font. */
	public function loadBmFontData(path:String):ResourceHandle<FontData> {
		var assets = owner.useAssets(), images = owner.useImages();
		helix.gyre.renderer.QuadBatch.installDistance();
		return new ResourceHandle(request('bmfont $path', path, (delivered, failed) -> BmFontReader.load(assets, images, path, delivered, failed), _ -> {},
			true));
	}

	/** Requests the text of an asset, read as UTF-8.

		A byte-order mark at the start is skipped. An asset that isn't UTF-8 text fails to load, the first byte that isn't logged.

		@param path  The asset's path, relative to the application's directory.
		@return  The text resource. */
	public function loadTextData(path:String):ResourceHandle<TextData> {
		var assets = owner.useAssets();
		return new ResourceHandle(request('text $path', path, (delivered, failed) -> assets.read(path, bytes -> {
			var text = try decodeText(bytes) catch (e:String) {
				failed(e);
				return;
			}
			delivered(new TextData(text));
		}, failed), _ -> {}, true));
	}

	/** Requests a sprite sheet exported by Aseprite: its JSON (`.json`, in the hash form or the array form) and the image its `meta.image`
		names, beside it. Each frame is a cell, in the file's order, shown for its `duration`. Each tag is a clip of its frames, in its
		direction: `forward`, `reverse`, `pingpong` (forward then back, its ends shown once) or `pingpong_reverse`. A second tag of a name
		is skipped, and a file without tags has one clip, `default`, of every frame. A trimmed frame is drawn at its place in its
		untrimmed source. A tag's `repeat`, its layers and its slices are ignored.

		The sheet is ready once its image is: the image is decoded with it, and isn't shared with a `loadImageData` of the same path. A
		file that isn't Aseprite's sheet, a rotated frame, a direction of another name, a frame outside its image, or an image that
		fails to load fails the sheet, the reason logged. Only the JSON is watched: a changed image is read again with the JSON once the
		JSON changes.

		@param path  The JSON asset's path, relative to the application's directory.
		@return  The sheet's handle, for `AnimatedSprite2d`.
		@throws String  Another extension. */
	public function loadSpriteSheet(path:String):ResourceHandle<SpriteSheet> {
		if (extension(path) != "json")
			throw 'resources: loadSpriteSheet reads Aseprite\'s .json, not $path';
		var assets = owner.useAssets(), images = owner.useImages();
		return new ResourceHandle(request('sprite sheet $path', path,
			(delivered, failed) -> AsepriteReader.load(this, assets, images, path, delivered, failed), sheet -> endUse((sheet : SpriteSheet).imageHandle),
			true));
	}

	/** Creates a sprite sheet of equal cells cut from an image, counted from the top left along each row, and retains it as a resource.
		Its clips are added in code (`SpriteSheet.addClip`). The sheet is ready at once, and retains its image, which may still load.
		Each call creates another sheet.

		@param imageHandle  The image's handle.
		@param cellWidth  A cell's width, in the image's pixels.
		@param cellHeight  A cell's height, in the image's pixels.
		@return  The sheet's handle, for `AnimatedSprite2d`.
		@throws String  `ResourceHandle.none`, a released image's handle, or a cell less than a pixel across. */
	public function createSpriteSheet(imageHandle:ResourceHandle<ImageData>, cellWidth:Int, cellHeight:Int):ResourceHandle<SpriteSheet> {
		if (imageHandle.toInt() == 0)
			throw 'resources: createSpriteSheet requires an image\'s handle, not ResourceHandle.none';
		if (cellWidth < 1 || cellHeight < 1)
			throw 'resources: createSpriteSheet requires cells a pixel or more across, not $cellWidth by $cellHeight';
		beginUse(imageHandle);
		return new ResourceHandle(create(new SpriteSheet(imageHandle, cellWidth, cellHeight, null), sheet -> endUse((sheet : SpriteSheet).imageHandle)));
	}

	/** Retains a mesh created in code, such as `MeshData.fromSphere(0.1, 8, 6)`, as a resource, so it and its copy on the GPU are
		counted and released as a loaded one is. One mesh used by many nodes is retained once: a second call with the same mesh returns
		the same handle.

		@param mesh  The mesh.
		@return  The mesh's handle. */
	public function createMeshData(mesh:MeshData):ResourceHandle<MeshData> {
		return new ResourceHandle(create(mesh, _ -> {}));
	}

	/** Retains an image created in code as a resource, so it is drawn by a sprite, a UI image or a material, and it and its copy on the
		GPU are counted and released as a loaded one is. A second call with the same image returns the same handle.

		@param image  The image.
		@return  The image's handle. */
	public function createImageData(image:ImageData):ResourceHandle<ImageData> {
		return new ResourceHandle(create(image, _ -> {}));
	}

	/** Creates a sound from samples and retains it as a resource, stored whole as a loaded sound is. Each call creates another sound.
		Once the sound is released, its memory is released.

		@param samples  32-bit float PCM at 44100 Hz, -1 to 1, interleaved when stereo. The samples are copied, and a partial frame at
			the end is ignored.
		@param channelCount  The channels, 1 (mono) or 2 (stereo).
		@return  The sound's handle.
		@throws String  When channelCount isn't 1 or 2, or the samples don't contain a whole frame. */
	public function createAudioData(samples:Bytes, channelCount:Int):ResourceHandle<AudioData> {
		var audio = owner.useAudio();
		return new ResourceHandle(create(audio.createAudioData(samples, channelCount), d -> audio.unload((d : AudioData))));
	}

	/** Retains a surface shader as a resource, so materials share it and its programs on the GPU are counted and released as a loaded
		resource is. A second call with the same shader returns the same handle. In development, the shader is replaced in place when its
		file changes, and its handle remains the same.

		```haxe
		var flashHandle = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
		```

		@param shader  The shader, from `Material3d.compileSurface`.
		@return  The shader's handle, for `createMaterial3d` and `cloneMaterial3d`.
		@throws String  A shader that isn't from `Material3d.compileSurface`. */
	public function createShader(shader:Shader):ResourceHandle<Shader> {
		if (shader == null || !helix.gyre.renderer.SurfaceShaders.isSurface(shader))
			throw 'resources: createShader requires a surface shader, from Material3d.compileSurface';
		helix.gyre.renderer.SurfaceShaders.install(owner);
		var handle = create(shader, _ -> {});
		ResourceTable.entryOf(handle).surfaceShader = true;
		return new ResourceHandle(handle);
	}

	/** Creates a material: white, rough and not metallic, opaque, and lit. Its values are set through its handle's resource, which is
		ready at once (`materialHandle.resource.color = 0xFFFF0000`). The material retains its shader and its texture.

		@param shaderHandle  Optional. A surface shader's handle, from `createShader`. When omitted, the material is shaded by its values
			alone.
		@return  The material's handle, for `Model3d.materialHandle`, `Mesh3d.materialHandle`, `Sprite3d.materialHandle` and
			`Model3d.fromMesh`.
		@throws String  A handle that isn't a shader's from `createShader`, or a released shader's handle. */
	public function createMaterial3d(?shaderHandle:ResourceHandle<Shader>):ResourceHandle<Material3d> {
		var material = new Material3d();
		if (shaderHandle != null && shaderHandle != ResourceHandle.none)
			material.useShader(surfaceShader(shaderHandle, "createMaterial3d"));
		return new ResourceHandle(create(material, m -> (m : Material3d).release()));
	}

	// A surface shader's handle, checked: a live shader's from createShader.
	static function surfaceShader(handle:ResourceHandle<Shader>, call:String):ResourceHandle<Shader> {
		var entry = ResourceTable.entryOf(handle.toInt());
		if (entry == null || entry.surfaceShader != true)
			throw 'resources: $call requires a surface shader\'s handle, from createShader';
		return handle;
	}

	/** Creates a copy of a material: its shader, its values and its textures, those read from a model's file included. A change to one
		isn't applied to the other, so a file's material is changed for one model through a copy assigned to its parts.

		@param materialHandle  The material copied, from `createMaterial3d`, `cloneMaterial3d` or a model's part
			(`Mesh3d.materialHandle`).
		@param shaderHandle  Optional. A surface shader's handle, from `createShader`, which shades the copy in place of the material's
			own. Every value and texture is copied, so a file's material is flashed or tinted by a shader and retains its maps.
		@return  The copy's handle.
		@throws String  `ResourceHandle.none`, a released material's handle, or a shader's handle that isn't from `createShader`. */
	public function cloneMaterial3d(materialHandle:ResourceHandle<Material3d>, ?shaderHandle:ResourceHandle<Shader>):ResourceHandle<Material3d> {
		var entry = ResourceTable.entryOf(materialHandle.toInt());
		if (entry == null)
			throw 'resources: cloneMaterial3d requires a material\'s handle, not ResourceHandle.none';
		var shader:ResourceHandle<Shader> = shaderHandle != null
			&& shaderHandle != ResourceHandle.none ? surfaceShader(shaderHandle, "cloneMaterial3d") : ResourceHandle.none;
		var source:Material3d = entry.resource;
		var copy = source.copy();
		if (shader != ResourceHandle.none)
			copy.useShader(shader);
		return new ResourceHandle(create(copy, m -> (m : Material3d).release()));
	}

	/** Ends the use of a resource created in code by the scenes whose code created it, before those scenes end, for an application
		that creates resources over a long scene. For a resource created before the first scene's `preload`, the application's use
		ends. The resource is released at once, unless an object retains it, and its handle isn't valid after that. A loaded resource is
		released by its scenes, and doesn't require it.

		@param handle  The resource's handle, from a `create` or `clone` call.
		@throws String  A handle of a loaded resource, a handle whose scene's use has ended already, `ResourceHandle.none`, or a released
			resource's handle. */
	public function release<T>(handle:ResourceHandle<T>):Void {
		var entry = ResourceTable.entryOf(handle.toInt());
		if (entry == null)
			throw 'resources: release requires a resource\'s handle, not ResourceHandle.none';
		if (entry.path != null)
			throw 'resources: ${entry.path} is loaded, and is released once the scenes that request it end';
		if (entry.scenes.length == 0 && !entry.kept)
			throw 'resources: the scenes\' use of handle ${handle.toInt()} has ended already';
		for (scene in entry.scenes)
			requested.get(scene).remove(entry);
		entry.scenes.resize(0);
		entry.kept = false;
		settle(entry);
	}

	// Opens a scene's requests: each request from now on is this scene's, until another scene's requests begin. Returns the scene's
	// number, for endSceneRequests. The engine calls it before the scene's preload.

	@:allow(helix.gyre)
	function beginSceneRequests():Int {
		var scene = nextScene++;
		scenes.push(scene);
		requested.set(scene, []);
		return scene;
	}

	// Ends a scene's requests: each resource it requested is released unless another scene requested it, an object uses it, or the
	// application retains it. The engine calls it once the next scene's preload has issued its requests, so a resource both request is
	// retained, or once the application ends.

	@:allow(helix.gyre)
	function endSceneRequests(scene:Int):Void {
		var list = requested.get(scene);
		if (list == null)
			throw 'resources: scene $scene\'s requests aren\'t open';
		requested.remove(scene);
		scenes.remove(scene);
		for (entry in list)
			if (!entry.released) {
				entry.scenes.remove(scene);
				settle(entry);
			}
	}

	// The failures of a scene's requests, each the asset's path and the reason, once each of them is ready or has failed; null while
	// any of them loads.

	@:allow(helix.gyre)
	function sceneFailures(scene:Int):Null<Array<String>> {
		var list = requested.get(scene);
		if (list == null)
			throw 'resources: scene $scene\'s requests aren\'t open';
		var failures = [];
		for (entry in list)
			if (!entry.released) {
				if (entry.failed)
					failures.push(entry.failure);
				else if (!entry.ready)
					return null;
			}
		return failures;
	}

	// An object starts using a resource, which is retained until the object's endUse. `ResourceHandle.none` is ignored.

	@:allow(helix.gyre)
	function beginUse<T>(handle:ResourceHandle<T>):Void {
		var entry = ResourceTable.entryOf(handle.toInt());
		if (entry != null)
			entry.uses++;
	}

	// An object stops using a resource, which is released unless a scene, another object or the application retains it. `ResourceHandle.none` is ignored.

	@:allow(helix.gyre)
	function endUse<T>(handle:ResourceHandle<T>):Void {
		var entry = liveEntryOf(handle.toInt());
		if (entry == null)
			return;
		if (entry.uses == 0)
			throw 'resources: endUse of handle ${handle.toInt()} without its beginUse';
		entry.uses--;
		settle(entry);
	}

	// An object starts using a resource through the registry retaining it, for an object that doesn't know its application, such as a
	// UI node. `ResourceHandle.none` is ignored.

	@:allow(helix.gyre)
	static function beginObjectUse<T>(handle:ResourceHandle<T>):Void {
		var entry = ResourceTable.entryOf(handle.toInt());
		if (entry != null)
			entry.registry.beginUse(handle);
	}

	// An object stops using a resource through the registry retaining it (beginObjectUse). `ResourceHandle.none` is ignored.

	@:allow(helix.gyre)
	static function endObjectUse<T>(handle:ResourceHandle<T>):Void {
		var entry = liveEntryOf(handle.toInt());
		if (entry != null)
			entry.registry.endUse(handle);
	}

	// Applies the changed assets loaded since the last call, at the start of a frame, and calls the replace listeners.

	@:allow(helix.gyre)
	function poll():Void {
		if (waiting.length > 0)
			for (check in waiting.copy())
				check();
		if (arrived.length == 0)
			return;
		var now = arrived.copy();
		arrived.resize(0);
		for (a in now) {
			var entry = a.entry, old = a.entry.resource;
			entry.resource = a.resource;
			entry.ready = true;
			entry.failed = false;
			entry.failure = null;
			for (listener in replaceListeners.copy())
				listener(new ResourceHandle(entry.handle), old);
			if (old != null)
				entry.dispose(old);
		}
	}

	// Releases every resource, as the application ends. The scenes' and the application's uses end first, so each resource that only
	// they retained is released, and with it its uses of others. A resource an object still retains (a model never added to a tree, or
	// one retained elsewhere) is then released last first, and a use it ends of a resource released already is ignored.

	@:allow(helix.gyre)
	function dispose():Void {
		scenes.resize(0);
		requested.clear();
		for (entry in entries.copy())
			if (!entry.released) {
				entry.scenes.resize(0);
				entry.kept = false;
			}
		for (entry in entries.copy())
			if (!entry.released)
				settle(entry);
		ending++;
		try {
			while (entries.length > 0)
				releaseEntry(entries[entries.length - 1]);
		} catch (e:Dynamic) {
			ending--;
			throw e;
		}
		ending--;
	}

	// Positive while an application's dispose releases the resources objects still retain: a use ended of a resource released already
	// is ignored then.
	static var ending = 0;

	// The entry a handle refers to, or null for 0; null too for a released resource's handle while an application's dispose releases
	// the resources objects retain (ending).
	static function liveEntryOf(handle:Int):Null<ResourceEntry>
		return ending > 0 && ResourceTable.isReleased(handle) ? null : ResourceTable.entryOf(handle);

	// The entry for a key, created and its load started on the first request, and the request attributed to the current scene.
	function request(key:String, path:String, load:(delivered:Any->Void, failed:String->Void)->(Void->Void), dispose:Any->Void, watched:Bool):Int {
		var entry = shared.get(key);
		if (entry == null) {
			entry = new ResourceEntry(path, key, load, dispose);
			shared.set(key, entry);
			add(entry);
			if (watched) {
				var watching = entry;
				entry.unwatch = owner.useAssets().watch(path, _ -> reload(watching));
			}
		}
		attribute(entry);
		return entry.handle;
	}

	// A resource created in code, its use the current scene's as a request is, or the application's before any scene's.
	function create(resource:{}, dispose:Any->Void):Int {
		if (resource == null)
			throw 'resources: a create call requires the resource, not null';
		var entry = created.get(resource);
		if (entry == null) {
			entry = new ResourceEntry(null, null, null, dispose);
			entry.resource = resource;
			entry.ready = true;
			entry.registry = this;
			created.set(resource, entry);
			ResourceTable.allocate(entry);
			entries.push(entry);
		}
		attribute(entry);
		return entry.handle;
	}

	// A resource created in code and retained by one object alone, its use begun: a model's data's mesh or material, or a model's own
	// material (Model3d.fromMesh). It isn't any scene's, and is released with that object's endUse.

	@:allow(helix.gyre)
	function createOwned(resource:{}, dispose:Any->Void):Int {
		var entry = new ResourceEntry(null, null, null, dispose);
		entry.resource = resource;
		entry.ready = true;
		entry.registry = this;
		entry.uses = 1;
		ResourceTable.allocate(entry);
		entries.push(entry);
		return entry.handle;
	}

	// A resource created in code replaced under its handle, as a changed asset's data is (poll): the replace listeners called with the
	// old resource, then the old resource released through the entry's dispose.

	@:allow(helix.gyre)
	function replaceCreated(handle:Int, resource:{}):Void {
		var entry = ResourceTable.entryOf(handle);
		var old = entry.resource;
		entry.resource = resource;
		for (listener in replaceListeners.copy())
			listener(new ResourceHandle(handle), old);
		if (old != null)
			entry.dispose(old);
	}

	// The entry allocated and its first load started.

	@:allow(helix.gyre)
	function add(entry:ResourceEntry):Void {
		entry.registry = this;
		ResourceTable.allocate(entry);
		entries.push(entry);
		start(entry);
	}

	// The first load started, counted as pending until it delivers or fails.
	function start(entry:ResourceEntry):Void {
		pendingCount++;
		// Whether the load ended, which it may during the call, as a merge of models that are ready does: it isn't stopped after it.
		var ended = false;
		var abort = entry.load(resource -> {
			ended = true;
			entry.abort = null;
			pendingCount--;
			entry.resource = resource;
			entry.ready = true;
		}, why -> {
			ended = true;
			entry.abort = null;
			pendingCount--;
			entry.failed = true;
			entry.failure = described(entry.path, why);
			Log.warn(entry.failure, "resources");
		});
		if (!ended)
			entry.abort = abort;
	}

	// The request is the current scene's, or the application's before any scene's requests begin.
	function attribute(entry:ResourceEntry):Void {
		if (scenes.length == 0) {
			entry.kept = true;
			return;
		}
		var scene = requesting != 0 && requested.exists(requesting) ? requesting : scenes[scenes.length - 1];
		if (entry.scenes.indexOf(scene) < 0) {
			entry.scenes.push(scene);
			requested.get(scene).push(entry);
		}
	}

	// A changed asset loaded beside its data, applied at the next poll. A first load still in flight starts again.
	function reload(entry:ResourceEntry):Void {
		if (entry.released)
			return;
		if (entry.abort != null) {
			entry.abort();
			entry.abort = null;
			pendingCount--;
			start(entry);
			return;
		}
		if (entry.reloadAbort != null)
			entry.reloadAbort();
		entry.reloadAbort = entry.load(resource -> {
			entry.reloadAbort = null;
			// A newer copy replaces one that arrived before it and wasn't applied yet.
			for (a in arrived.copy())
				if (a.entry == entry) {
					arrived.remove(a);
					entry.dispose(a.resource);
				}
			arrived.push({entry: entry, resource: resource});
		}, why -> {
			entry.reloadAbort = null;
			Log.warn(described(entry.path, why) + (entry.ready ? '; the resource retains its data' : ''), "resources");
		});
	}

	// Releases an entry unless a scene, an object or the application retains it.
	function settle(entry:ResourceEntry):Void
		if (!entry.retained())
			releaseEntry(entry);

	// The loads stopped, the handle invalid from then on, the release listeners called, and the data released through its service.
	function releaseEntry(entry:ResourceEntry):Void {
		if (entry.released)
			return;
		if (entry.abort != null) {
			entry.abort();
			entry.abort = null;
			pendingCount--;
		}
		if (entry.reloadAbort != null) {
			entry.reloadAbort();
			entry.reloadAbort = null;
		}
		if (entry.unwatch != null)
			entry.unwatch();
		for (a in arrived.copy())
			if (a.entry == entry) {
				arrived.remove(a);
				entry.dispose(a.resource);
			}
		if (entry.key != null)
			shared.remove(entry.key);
		else if (entry.path == null && entry.resource != null)
			created.remove(entry.resource);
		entries.remove(entry);
		var handle = new ResourceHandle<Dynamic>(entry.handle),
			resource = entry.resource;
		ResourceTable.free(entry);
		for (listener in releaseListeners.copy())
			listener(handle, resource);
		if (resource != null)
			entry.dispose(resource);
		entry.resource = null;
	}

	static function described(path:String, why:String):String
		return path == null || StringTools.startsWith(why, path) ? why : '$path: $why';

	static function extension(path:String):String {
		var dot = path.lastIndexOf("."),
			slash = Std.int(Math.max(path.lastIndexOf("/"), path.lastIndexOf("\\")));
		return dot > slash ? path.substr(dot + 1).toLowerCase() : "";
	}

	// UTF-8 text, without a byte-order mark at its start.
	static function decodeText(bytes:Bytes):String {
		var start = bytes.length >= 3 && bytes.get(0) == 0xEF && bytes.get(1) == 0xBB && bytes.get(2) == 0xBF ? 3 : 0;
		return Utf8Text.decode(bytes, start, bytes.length - start);
	}

	/** Requests a map created in Tiled, saved as JSON (`.tmj`, or `.json`): its tilesets in `.tsj` files of their own beside it, and the
		images its tilesets, tiles and image layers name, decoded, for `TileMap2d`. A tileset that can't be read fails the map, logged. An
		image that can't be read or decoded is logged, and its tiles are drawn magenta.

		The map's file, its tilesets' files and its images are watched: a change of any of them loads the map again with every file it
		names, and each `TileMap2d` of the map creates its layers again from the new data, the cells set by the application discarded.

		@param path  The map's path, relative to the application's directory.
		@return  The map's data's handle, for `TileMap2d`.
		@throws String  Another extension. */
	public function loadTileMapData(path:String):ResourceHandle<helix.services.tilemaps.TileMapData> {
		switch extension(path) {
			case "tmj" | "json":
			case _:
				throw 'resources: loadTileMapData reads Tiled\'s .tmj or .json, not $path';
		}
		var maps = new helix.services.tilemaps.TileMaps(owner.useAssets(), owner.useImages());
		installTileMaps();
		var handle = 0, watched = new Map<String, Void->Void>();
		// The data's images are registered as each copy arrives, and the files it names watched. A copy loaded again replaces the
		// TileMap2d's layers at the poll that applies it (installTileMaps).
		var arrived = (data:helix.services.tilemaps.TileMapData, delivered:Any->Void) -> {
			TileMapParts.register(this, data);
			watchNamed(ResourceTable.entryOf(handle), data, watched);
			delivered(data);
		};
		handle = request('tile map $path', path, (delivered, failed) -> maps.loadTiled(path, data -> arrived(data, delivered), failed),
			data -> TileMapParts.unregister(this, (data : helix.services.tilemaps.TileMapData)), true);
		return new ResourceHandle(handle);
	}

	// Whether the replace listener of the tile maps' data is added.
	var tileMapsInstalled = false;

	// Adds the replace listener of the tile maps' data, by the first loadTileMapData: data loaded again creates its TileMap2d's layers
	// again, before the old data is released.
	function installTileMaps():Void {
		if (tileMapsInstalled)
			return;
		tileMapsInstalled = true;
		replaceListeners.push((handle, _) -> TileMap2d.replaced(handle.toInt()));
	}

	// The files a tile map's data names watched beside its own, each once: its tilesets' files and its images. A change of one loads the
	// map again. The entry's unwatch stops them with its own.
	function watchNamed(entry:Null<ResourceEntry>, data:helix.services.tilemaps.TileMapData, watched:Map<String, Void->Void>):Void {
		if (entry == null || entry.released)
			return;
		var paths = [for (tileset in data.map.tilesets) if (tileset.path != "") tileset.path];
		for (image in data.imagePaths)
			if (paths.indexOf(image) < 0)
				paths.push(image);
		var assets = owner.useAssets();
		for (path in paths)
			if (!watched.exists(path))
				watched.set(path, assets.watch(path, _ -> reload(entry)));
		var own = entry.unwatch;
		if (own == null || !watched.exists(""))
			entry.unwatch = () -> {
				if (own != null)
					own();
				for (unwatch in watched)
					if (unwatch != null)
						unwatch();
				watched.clear();
			};
		watched.set("", null);
	}
}
