package helix.gyre;

import haxe.io.Bytes;
import helix.formats.text.Utf8Text;
import helix.geometry.Mesh3d;
import helix.log.Log;
import helix.services.assets.Assets;
import helix.services.audio.Audio;
import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.fonts.FontData;
import helix.services.fonts.Fonts;
import helix.services.images.ImageData;
import helix.services.images.Images;
import helix.services.models.ModelData;
import helix.services.models.Models;

/** Provides an application's resources, loaded from its assets: a model's data, animations, images, sounds, fonts and text.

	An asset is a file the application ships. A resource is the shared data loaded from an asset. An object, such as a node or a voice,
	is the application's own, and uses resources. A glTF file is an asset, the meshes and textures read from it are resources, and each
	`Model3d` placed in a scene is an object.

	Each resource is retained here and referred to by a `ResourceHandle`, returned at once by a request. A node, a material or a skin is
	assigned the handle, and doesn't draw the resource until the resource is ready: a model's meshes aren't drawn, and an image is drawn
	as a checkered placeholder. An application works with handles, and the objects have the properties it reads. A resource requested
	during `Scene.preload` is ready before that scene's `enter` is called.

	There is one resource for each path. A second request for the same path returns the same handle, and the file isn't loaded
	again. A resource created in code is retained in the same way, without a path (`createMesh3d`, `createImageData`, `createAudioData`).
	Every resource is counted alike: it is retained while a current scene has requested it, an object uses it, or a resource created in
	code hasn't been released, and is released after that, with its copy on the GPU. A request is the current scene's, wherever it is
	issued: in `preload`, `enter` or `update`. A resource requested before the first scene's `preload` is retained while the application
	runs. On a scene change, the next scene's requests are issued before the current scene's are released, so a resource both scenes
	request isn't loaded again. A resource is replaced on an object by assigning another handle (`model.parts[0].meshHandle = other`).

	A failed load is logged with the asset's path and the reason, and the handle doesn't refer to any data.

	A changed asset is loaded again once the assets are notified of the change (`Assets.notifyChanged`, which a page's development
	build calls), and its handle refers to the new data from the start of the next frame, so every object that uses it displays the new
	contents. The old data is retained when the new fails to load. A failed asset that is changed and then loads becomes ready. Only the
	requested file is watched: a change of a file that a glTF or OBJ file names, such as its buffer or a texture, isn't detected. A
	stream isn't loaded again. */
class Resources {
	// The glyphs a font is rasterized with: printable ASCII and Latin-1's.
	static final CODEPOINTS = [for (c in 32...127) c].concat([for (c in 0xA0...0x100) c]);

	/** Gets the count of resources requested that aren't ready yet and haven't failed. */
	public var pendingCount(default, null):Int = 0;

	final assets:Assets;
	final images:Images;
	final fonts:Fonts;
	final models:Models;
	final audio:Audio;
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

	// Created by the engine over the services it constructed, which it polls.

	@:allow(helix.gyre)
	function new(assets:Assets, images:Images, fonts:Fonts, models:Models, audio:Audio) {
		this.assets = assets;
		this.images = images;
		this.fonts = fonts;
		this.models = models;
		this.audio = audio;
	}

	/** Requests an asset's resources without creating any object, so they are ready when they are first used. An asset requested
		during `Scene.preload` is ready before that scene's `enter` is called.

		The extension chooses the call: `.gltf`, `.glb` and `.obj` are `loadModelData`, `.png`, `.jpg`, `.jpeg`, `.bmp`, `.tga` and
		`.gif` are `loadImageData`, `.wav`, `.ogg`, `.mp3` and `.flac` are `loadAudioData`, and `.txt`, `.json`, `.csv` and `.xml` are
		`loadTextData`, matched without regard to case. A font is rasterized at a size, and is requested with `loadFontData`.

		@param path  The asset's path, relative to the application's directory.
		@throws String  Another extension, `.ttf` and `.otf` included. */
	public function preload(path:String):Void {
		switch extension(path) {
			case "gltf" | "glb" | "obj":
				loadModelData(path);
			case "png" | "jpg" | "jpeg" | "bmp" | "tga" | "gif":
				loadImageData(path);
			case "wav" | "ogg" | "mp3" | "flac":
				loadAudioData(path);
			case "txt" | "json" | "csv" | "xml":
				loadTextData(path);
			case "ttf" | "otf":
				throw 'resources: preload doesn\'t request a font, which is rasterized at a size: request $path with loadFontData(path, size)';
			case _:
				throw 'resources: preload doesn\'t request the asset $path by its extension: request it with its load call, such as loadTextData';
		}
	}

	/** Requests a model's data from a glTF (`.gltf` or `.glb`) or OBJ (`.obj`) asset: its meshes, textures, skeleton and animations,
		shared by every `Model3d` created with it.

		@param path  The asset's path, relative to the application's directory.
		@return  The model's data's handle.
		@throws String  Another extension. */
	public function loadModelData(path:String):ResourceHandle<ModelData> {
		var gltf = switch extension(path) {
			case "gltf" | "glb": true;
			case "obj": false;
			case _: throw 'resources: loadModelData reads a .gltf, .glb or .obj asset, not $path';
		}
		return new ResourceHandle(request('model $path', path,
			(delivered, failed) -> gltf ? models.loadGltf(path, delivered, failed) : models.loadObj(path, delivered, failed),
			model -> (model : ModelData).dispose(), true));
	}

	/** Requests the animations of a glTF asset (`.gltf` or `.glb`), to be played by a model created from another asset
		(`Model3d.addAnimations`).

		@param path  The asset's path, relative to the application's directory.
		@return  The animations.
		@throws String  Another extension. */
	public function loadAnimationData(path:String):ResourceHandle<AnimationData> {
		switch extension(path) {
			case "gltf" | "glb":
			case _:
				throw 'resources: loadAnimationData reads a .gltf or .glb asset, not $path';
		}
		// The model's images are decoded with it, and released once its animations are retained.
		return new ResourceHandle(request('animations $path', path, (delivered, failed) -> models.loadGltf(path, model -> {
			var animations = new AnimationData(model.animations);
			model.dispose();
			delivered(animations);
		}, failed), _ -> {}, true));
	}

	/** Requests a sound from a WAV, Ogg Vorbis, MP3 or FLAC asset, decoded whole.

		@param path  The asset's path, relative to the application's directory.
		@return  The sound's data. */
	public function loadAudioData(path:String):ResourceHandle<AudioData> {
		return new ResourceHandle(request('audio $path', path, (delivered, failed) -> audio.load(path, delivered, failed),
			data -> audio.unload((data : AudioData)), true));
	}

	/** Requests a sound that is streamed from its asset as it plays, for music. A stream isn't shared: each request returns a stream
		of its own.

		@param path  The asset's path, relative to the application's directory.
		@return  The stream. */
	public function loadAudioStream(path:String):ResourceHandle<AudioStream> {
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
		return new ResourceHandle(request('image $path', path, (delivered, failed) -> images.load(path, delivered, failed), _ -> {}, true));
	}

	/** Requests a font from a TrueType or OpenType asset, rasterized at a size. There is one resource for each path and size.

		The glyphs rasterized are printable ASCII (U+0020 to U+007E) and Latin-1's (U+00A0 to U+00FF).

		@param path  The asset's path, relative to the application's directory.
		@param size  The font's size, in design pixels.
		@return  The font. */
	public function loadFontData(path:String, size:Int):ResourceHandle<FontData> {
		return new ResourceHandle(request('font $size $path', path, (delivered, failed) -> fonts.load(path, size, CODEPOINTS, delivered, failed), _ -> {},
			true));
	}

	/** Requests the text of an asset, read as UTF-8.

		A byte-order mark at the start is skipped. An asset that isn't UTF-8 text fails to load, the first byte that isn't logged.

		@param path  The asset's path, relative to the application's directory.
		@return  The text resource. */
	public function loadTextData(path:String):ResourceHandle<TextData> {
		return new ResourceHandle(request('text $path', path, (delivered, failed) -> assets.read(path, bytes -> {
			var text = try decodeText(bytes) catch (e:String) {
				failed(e);
				return;
			}
			delivered(new TextData(text));
		}, failed), _ -> {}, true));
	}

	/** Retains a mesh created in code, such as `Mesh3d.fromSphere(0.1, 8, 6)`, as a resource, so its copy on the GPU is counted and
		released as a loaded one is. One mesh used by many nodes is retained once: a second call with the same mesh returns the same
		handle.

		@param mesh  The mesh.
		@return  The mesh's handle. */
	public function createMesh3d(mesh:Mesh3d):ResourceHandle<Mesh3d> {
		return new ResourceHandle(create(mesh, _ -> {}));
	}

	/** Retains an image created in code as a resource, so it is drawn by a sprite, a UI image or a material, and its copy on the GPU is
		counted and released as a loaded one is. A second call with the same image returns the same handle.

		@param image  The image.
		@return  The image's handle. */
	public function createImageData(image:ImageData):ResourceHandle<ImageData> {
		return new ResourceHandle(create(image, _ -> {}));
	}

	/** Retains a sound created in code, such as one from `Audio.createAudioData`, as a resource. A second call with the same data returns
		the same handle. Once released, the data is unloaded (`Audio.unload`).

		@param data  The sound's data.
		@return  The sound's handle. */
	public function createAudioData(data:AudioData):ResourceHandle<AudioData> {
		return new ResourceHandle(create(data, d -> audio.unload((d : AudioData))));
	}

	/** Releases the application's claim on a resource created in code. It is released once an object doesn't use it, and its handle isn't
		valid after that. A loaded resource is released by the scenes, and doesn't require it.

		@param handle  The resource's handle, from a `create` call.
		@throws String  A handle of a loaded resource, a handle already passed to `release`, `ResourceHandle.none`, or a released resource's
			handle. */
	public function release<T>(handle:ResourceHandle<T>):Void {
		var entry = ResourceTable.entryOf(handle.toInt());
		if (entry == null)
			throw 'resources: release requires a resource\'s handle, not ResourceHandle.none';
		if (entry.path != null)
			throw 'resources: ${entry.path} is loaded, and is released once the scenes that request it end';
		if (!entry.claimed)
			throw 'resources: handle ${handle.toInt()} was released already';
		entry.claimed = false;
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
		var entry = ResourceTable.entryOf(handle.toInt());
		if (entry == null)
			return;
		if (entry.uses == 0)
			throw 'resources: endUse of handle ${handle.toInt()} without its beginUse';
		entry.uses--;
		settle(entry);
	}

	// Applies the changed assets loaded since the last call, at the start of a frame, and calls the replace listeners.

	@:allow(helix.gyre)
	function poll():Void {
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

	// Releases every resource, as the application ends.

	@:allow(helix.gyre)
	function dispose():Void {
		for (entry in entries.copy())
			releaseEntry(entry);
		scenes.resize(0);
		requested.clear();
	}

	// The entry for a key, created and its load started on the first request, and the request attributed to the current scene.
	function request(key:String, path:String, load:(delivered:Any->Void, failed:String->Void)->(Void->Void), dispose:Any->Void, watched:Bool):Int {
		var entry = shared.get(key);
		if (entry == null) {
			entry = new ResourceEntry(path, key, load, dispose);
			shared.set(key, entry);
			add(entry);
			if (watched) {
				var watching = entry;
				entry.unwatch = assets.watch(path, _ -> reload(watching));
			}
		}
		attribute(entry);
		return entry.handle;
	}

	// A resource created in code, retained by the application until release.
	function create(resource:{}, dispose:Any->Void):Int {
		if (resource == null)
			throw 'resources: a create call requires the resource, not null';
		var entry = created.get(resource);
		if (entry == null) {
			entry = new ResourceEntry(null, null, null, dispose);
			entry.resource = resource;
			entry.ready = true;
			created.set(resource, entry);
			ResourceTable.allocate(entry);
			entries.push(entry);
		}
		entry.claimed = true;
		return entry.handle;
	}

	// The entry allocated and its first load started.
	function add(entry:ResourceEntry):Void {
		ResourceTable.allocate(entry);
		entries.push(entry);
		start(entry);
	}

	// The first load started, counted as pending until it delivers or fails.
	function start(entry:ResourceEntry):Void {
		pendingCount++;
		entry.abort = entry.load(resource -> {
			entry.abort = null;
			pendingCount--;
			entry.resource = resource;
			entry.ready = true;
		}, why -> {
			entry.abort = null;
			pendingCount--;
			entry.failed = true;
			entry.failure = described(entry.path, why);
			Log.warn(entry.failure, "resources");
		});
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
		else if (entry.path == null)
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
		return StringTools.startsWith(why, path) ? why : '$path: $why';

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
}
