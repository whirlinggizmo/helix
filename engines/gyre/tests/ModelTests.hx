import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ModelParts;
import helix.gyre.Node3d;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.SceneWalk;
import helix.services.assets.FileSystemSource;
import helix.services.models.ModelData;

/** A scene whose code is provided by the test: its preload, its enter, each fixed step and its update, each called with the scene. */
class ModelScene extends LayeredScene {
	/** Gets or sets the code called in preload, or null. */
	public var onPreload:ModelScene->Void = null;

	/** Gets or sets the code called in enter, or null. */
	public var onEnter:ModelScene->Void = null;

	/** Gets or sets the code called at each fixed step, or null. */
	public var onStep:ModelScene->Void = null;

	/** Gets or sets the code called in exit, or null. */
	public var onExit:ModelScene->Void = null;

	/** Creates a scene without code. */
	public function new() {
		super();
	}

	override public function preload(resources:Resources):Void
		if (onPreload != null)
			onPreload(this);

	override public function enter():Void
		if (onEnter != null)
			onEnter(this);

	override public function fixedUpdate(step:Float):Void
		if (onStep != null)
			onStep(this);

	override public function exit():Void
		if (onExit != null)
			onExit(this);
}

/** Sorts indices by their keys, for the check of the renderer's typed sort. */
@:access(helix.gyre.renderer.IndexSort)
class KeyOrder extends helix.gyre.renderer.IndexSort {
	/** Gets the keys, by index. */
	public final keys:Array<Int>;

	/** Creates the order of keys. */
	public function new(keys:Array<Int>) {
		super();
		this.keys = keys;
	}

	override function before(a:Int, b:Int):Bool
		return keys[a] < keys[b];
}

/** Checks Gyre's models, unlit (RENDERER.md step 4), over the platform's fakes and a stand-in GPU that records its draws: the pass and
	the walk installed by the first model; a material created, its values clamped, copied, its texture retained, and released with its
	last use; `Model3d.fromMesh` with a material and with one of its own; a file's meshes and materials registered with its data,
	shared by every model created with it, replaced on one model alone, and released with the data; the visible parts culled by the
	camera's frustum, sorted by material and mesh, and a run of one mesh and one material drawn as one instanced draw of 72-byte records;
	a mesh uploaded at its first draw, once; a surface not drawn while its texture loads, drawn magenta after its texture failed; a
	model's own material for every part and its tint; a model moved in fixed steps drawn between its steps; a changed model file
	replacing its meshes and materials in place; the meshes created again after a lost context; and a model's bounds. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class ModelTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	static function refused(f:Void->Void):Bool {
		try {
			f();
		} catch (e:Dynamic) {
			return true;
		}
		return false;
	}

	static var system:FakeSystem;
	static var events:FakeEvents;
	static var graphics:RecordingGraphics;
	static var files:FakeFileSystem;
	static var decoder:PaintedDecoder;
	static var app:Application;
	static var saveFiles:FakeFileSystem;

	// The fakes an application is constructed over: a window 100 by 75 at a pixel ratio of 1, and the files the tests load.
	static function fakes(?options:ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		events = new FakeEvents();
		graphics = new RecordingGraphics();
		files = new FakeFileSystem();
		var window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var saves = saveFiles = new FakeFileSystem();
		files.files.set("parts.gltf", Bytes.ofString(gltf(2, "tex.png")));
		files.files.set("broken.gltf", Bytes.ofString(gltf(2, "missing.png")));
		files.files.set("tex.png", Bytes.ofString("2x2 ff00ff00"));
		files.files.set("wall.png", Bytes.ofString("4x4 ff0000ff"));
		files.files.set("bad.png", Bytes.ofString("junk"));
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: decoder = new PaintedDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	// A glTF of triangles, each mesh its own node and the same triangle: the first mesh's material red, the second's textured by an image
	// file, and a third mesh and more without a material.
	static function gltf(meshCount:Int, image:String, swapped = false):String {
		var b = new haxe.io.BytesOutput();
		for (v in [0., 0, 0, 1, 0, 0, 0, 1, 0])
			b.writeFloat(v);
		for (t in [0., 0, 1, 0, 0, 1])
			b.writeFloat(t);
		var meshes:Array<Dynamic> = [];
		for (i in 0...meshCount) {
			var primitive:Dynamic = {attributes: {POSITION: 0, TEXCOORD_0: 1}};
			if (i < 2)
				primitive.material = swapped ? 1 - i : i;
			meshes.push({primitives: [primitive]});
		}
		var document:Dynamic = {
			asset: {version: "2.0"},
			scene: 0,
			scenes: [{nodes: [for (i in 0...meshCount) i]}],
			nodes: [
				for (i in 0...meshCount)
					({
						mesh:i
					} : Dynamic)
			],
			meshes: meshes,
			materials: ([
				{
					pbrMetallicRoughness: {baseColorFactor: [1, 0, 0, 1], metallicFactor: 0.25, roughnessFactor: 0.5},
					emissiveFactor: [0, 0, 1],
					extensions: {KHR_materials_emissive_strength: {emissiveStrength: 3}}
				},
				{pbrMetallicRoughness: {baseColorTexture: {index: 0}}}
			] : Array<Dynamic>),
			textures: [{source: 0}],
			images: [{uri: image}],
			buffers: [
				{byteLength: 60, uri: "data:application/octet-stream;base64," + haxe.crypto.Base64.encode(b.getBytes())}
			],
			bufferViews: ([
				{buffer: 0, byteOffset: 0, byteLength: 36},
				{buffer: 0, byteOffset: 36, byteLength: 24}
			] : Array<Dynamic>),
			accessors: ([
				{
					bufferView: 0,
					componentType: 5126,
					count: 3,
					type: "VEC3",
					min: [0, 0, 0],
					max: [1, 1, 0]
				},
				{
					bufferView: 1,
					componentType: 5126,
					count: 3,
					type: "VEC2"
				}
			] : Array<Dynamic>)
		};
		return haxe.Json.stringify(document);
	}

	// One frame of a sixtieth of a second.
	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started(scene:ModelScene):Application {
		Application.createPlatform = fakes;
		app = new Application({
			title: "Models",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		app.start(scene);
		for (_ in 0...6)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene.world.root.children.length >= 0 ? app : app;
	}

	// The models' draws of the last frame: those through the unlit pipeline.
	static function modelDraws():Array<Dynamic> {
		return [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d];
	}

	// The x of a draw's instance's world position, read from its record.
	static function recordX(draw:Dynamic, instance:Int):Float {
		var bytes:Bytes = draw.instances;
		var offset:Int = draw.bufferOffsets[1], first:Int = draw.firstInstance;
		return bytes.getFloat(offset + (first + instance) * 72 + 12);
	}

	// A draw's instance's tint, 0xAARRGGBB, read from its record's bytes.
	static function recordTint(draw:Dynamic, instance:Int):Int {
		var bytes:Bytes = draw.instances;
		var offset:Int = draw.bufferOffsets[1], first:Int = draw.firstInstance;
		var at = offset + (first + instance) * 72 + 48;
		return bytes.get(at + 3) << 24 | bytes.get(at) << 16 | bytes.get(at + 1) << 8 | bytes.get(at + 2);
	}

	// Ends the frame's recording, so the next frame's draws are read alone.
	static function drawn():Array<Dynamic> {
		graphics.forget();
		frame();
		return modelDraws();
	}

	static function installation():Void {
		var scene = new ModelScene();
		started(scene);
		check(SceneWalk.collect == null && Renderer.walk3d == null, "the model pass and the walk aren't installed before a model");
		new Model3d();
		check(SceneWalk.collect != null && Renderer.walk3d != null, "the first model installs the pass and the walk");
		check(SceneWalk.followInWalk == null, "a model doesn't install the follow");
	}

	static function materials():Void {
		var scene = new ModelScene();
		started(scene);
		var resources = app.resources;
		var handle = resources.createMaterial3d();
		var m = handle.resource;
		check(handle.ready && m.color == 0xffffffff && m.metallic == 0 && m.roughness == 1 && m.lit && m.blend == Opaque && m.emissive == 0xff000000,
			"a material is white, not metallic, rough, lit and opaque");
		m.metallic = 2;
		m.roughness = -1;
		check(m.metallic == 1 && m.roughness == 0, "metallic and roughness are clamped");
		check(refused(() -> resources.createShader(Type.createEmptyInstance(helix.services.shaders.Shader))),
			"a shader that isn't a surface shader is refused");
		m.setShaderValue("flash", 1);
		check(m.getShaderValue("flash").x == 1 && m.getShaderValue("other").x == 0, "a material's value is retained, 0 for one that isn't set");
		var wall = resources.loadImageData("wall.png");
		frame();
		var wallEntry = ResourceTable.entryOf(wall.toInt());
		m.imageHandle = wall;
		check(wallEntry.uses == 1, "a material retains its texture");
		m.color = 0xff336699;
		var copyHandle = resources.cloneMaterial3d(handle);
		var copy = copyHandle.resource;
		check(copyHandle != handle
			&& copy.color == 0xff336699
			&& copy.metallic == 1
			&& copy.imageHandle == wall
			&& wallEntry.uses == 2,
			"a copy has the material's values and retains its texture");
		copy.color = 0xffffffff;
		check(m.color == 0xff336699, "a change to the copy isn't applied to the material");
		check(refused(() -> resources.cloneMaterial3d(ResourceHandle.none)), "a copy of ResourceHandle.none is refused");
		var model = scene.world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1, 1, 1)), copyHandle));
		resources.release(copyHandle);
		check(copyHandle.ready && wallEntry.uses == 2, "a material a model's part uses outlives the scene's use");
		model.dispose();
		check(refused(() -> copyHandle.ready) && wallEntry.uses == 1, "the material is released with its last use, and its texture's use ends");
		resources.release(handle);
		check(wallEntry.uses == 0, "the first material's use of the texture ends with it");

		// A model's own material.
		var mesh = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var own = Model3d.fromMesh(mesh);
		var ownMaterial = own.meshes[0].materialHandle;
		check(own.meshes.length == 1
			&& ownMaterial.ready
			&& ownMaterial.resource.color == 0xffffffff, "fromMesh without a material creates one");
		own.dispose();
		check(refused(() -> ownMaterial.ready), "the model's own material is released with the model");
		check(refused(() -> Model3d.fromMesh(ResourceHandle.none)), "fromMesh requires a mesh");
		check(new Model3d().animator.createAnimationLayer("Hip") == null, "a model without a skeleton doesn't create a layer");
	}

	static function fileParts():Void {
		var scene = new ModelScene();
		var data:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> data = app.resources.loadModelData("parts.gltf");
		started(scene);
		check(data.ready, "the model's data is ready in enter");
		var a = scene.world.root.add(new Model3d(data));
		var b = scene.world.root.add(new Model3d(data));
		check(a.meshes.length == 2 && b.meshes.length == 2, "a model has a part for each mesh");
		check(a.meshes[0].meshHandle == b.meshes[0].meshHandle && a.meshes[1].materialHandle == b.meshes[1].materialHandle,
			"the models created with one file's data share its meshes and materials");
		var red = a.meshes[0].materialHandle.resource;
		check(red.color == 0xffff0000 && near(red.metallic, .25) && near(red.roughness, .5), "a file's material is read from the file");
		check(red.emissive == 0xff0000ff && red.emissiveIntensity == 3, "with its emission and how strong it is");
		check(a.meshes[1].materialHandle.resource.fileImageHandle.ready, "a file's material retains its image");
		var other = app.resources.createMaterial3d();
		a.meshes[0].materialHandle = other;
		check(b.meshes[0].materialHandle.resource == red, "a part's material is replaced on one model alone");
		var meshEntry = ResourceTable.entryOf(a.meshes[1].meshHandle.toInt());
		check(meshEntry.uses == 3, "a file's mesh is used by its data and each part");
		var none = scene.world.root.add(new Model3d());
		check(none.meshes.length == 0, "a model without data doesn't have parts");
		none.modelHandle = data;
		check(none.meshes.length == 2, "the parts are created as data that is ready is assigned");
		none.modelHandle = ResourceHandle.none;
		check(none.meshes.length == 0 && meshEntry.uses == 3, "the parts' uses end as the data is unassigned");
		a.dispose();
		b.dispose();
		none.dispose();
		check(meshEntry.uses == 1, "the parts' uses end with their models");
		var parts = ModelParts.of(data.resource);
		var materialHandle = parts.materialHandles[0];
		app.changeScene(new ModelScene());
		for (_ in 0...4)
			frame();
		check(refused(() -> data.ready) && refused(() -> materialHandle.ready), "the file's meshes and materials are released with its data");
	}

	// The texture a model's draw binds as its surface's image: a lit draw binds the light table too, and a failed surface's its texel alone.
	static function imageOf(draw:Dynamic):Int
		return draw.textures[
			draw.textures.length == 1 ? 0 : app.renderer.installedModelPass.litProgram.surfaceSlot
		];

	static function drawing():Void {
		var scene = new ModelScene();
		var data:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> data = app.resources.loadModelData("parts.gltf");
		started(scene);
		var resources = app.resources;
		var box = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var blue = resources.createMaterial3d();
		blue.resource.color = 0xff0000ff;
		var green = resources.createMaterial3d();
		green.resource.color = 0xff00ff00;
		var models = [];
		for (x in [-1., 1, 0]) {
			var model = scene.world.root.add(Model3d.fromMesh(box, x == 0 ? green : blue));
			model.transform.position.set(x, 0, -5);
			models.push(model);
		}
		var buffersBefore = Lambda.count(graphics.buffers);
		var draws = drawn();
		check(draws.length == 2, 'a run of one mesh and one material is one draw (${draws.length} draws)');
		var bluePass = draws[0].instanceCount == 2 ? draws[0] : draws[1];
		var greenPass = bluePass == draws[0] ? draws[1] : draws[0];
		check(bluePass.instanceCount == 2 && greenPass.instanceCount == 1, "the two blue boxes are one instanced draw");
		check(draws[0] == (blue.toInt() < green.toInt() ? bluePass : greenPass), "the runs are sorted by material");
		check(near(recordX(bluePass, 0) + recordX(bluePass, 1), 0)
			&& Math.abs(recordX(bluePass, 0)) == 1, "each record contains its model's world position");
		check(bluePass.count == 36 && bluePass.pipeline.buffers[1].stride == 72 && bluePass.pipeline.buffers[1].instanced,
			"a box's 36 indices, instanced by 72-byte records");
		var program = app.renderer.installedModelPass.program != null ? app.renderer.installedModelPass.program : app.renderer.installedModelPass.litProgram;
		var place = program.shader.findUniformPlace(program.shader.getUniform("surfaceColor"));
		var block:Bytes = bluePass.uniforms[place.blockSlot] != null ? bluePass.uniforms[place.blockSlot] : bluePass.uniforms[4 + place.blockSlot];
		check(near(block.getFloat(place.offset), 0)
			&& near(block.getFloat(place.offset + 8), 1)
			&& near(block.getFloat(place.offset + 12), 1),
			"a run is drawn with its material's color");
		check(Lambda.count(graphics.buffers) > buffersBefore, "the mesh is uploaded at its first draw");
		var uploaded = Lambda.count(graphics.buffers);
		drawn();
		check(Lambda.count(graphics.buffers) == uploaded, "a mesh is uploaded once");

		// Culling, visibility and the model's own material and tint.
		models[0].transform.position.set(0, 0, 5);
		draws = drawn();
		check(draws.length == 2 && Lambda.fold(draws, (d, n) -> n + d.instanceCount, 0) == 2, "a model behind the camera is culled");
		models[1].visible = false;
		models[2].meshes[0].visible = false;
		draws = drawn();
		check(draws.length == 0, "a model that isn't visible and a part that isn't aren't drawn");
		models[1].visible = true;
		models[2].meshes[0].visible = true;
		models[2].materialHandle = blue;
		models[2].tint = 0x80102030;
		draws = drawn();
		check(draws.length == 1 && draws[0].instanceCount == 2, "a model's material is used for every part");
		var tints = [recordTint(draws[0], 0), recordTint(draws[0], 1)];
		check(tints.indexOf(0x80102030) >= 0 && tints.indexOf(0xffffffff) >= 0, "each record contains its model's tint");
		scene.world.camera.visible = true;

		// A file's parts: the textured one drawn with the file's image.
		var file = scene.world.root.add(new Model3d(data));
		file.transform.position.set(0, 0, -3);
		draws = drawn();
		check(draws.length == 3, 'a file\'s two parts are drawn beside the boxes (${draws.length})');
		check(Lambda.exists(draws, d -> graphics.textures.get(imageOf(d)).width == 2), "a file's material is drawn with the file's image");
		var broken = app.resources.loadModelData("broken.gltf");
		for (_ in 0...4)
			frame();
		file.modelHandle = broken;
		draws = drawn();
		var triangles:Array<Dynamic> = [for (d in draws) if (d.count == 3) d];
		check(broken.ready && triangles.length == 2, "a file whose image is missing loads, and its parts are drawn");
		var plain:Int = imageOf(triangles[0]),
			missing:Int = imageOf(triangles[1]);
		check(plain != missing && graphics.textures.get(plain).width == 1 && graphics.textures.get(missing).width == 1,
			"its textured part is drawn with a 1x1 texture of its own, the magenta one, beside its plain part's white");

		// A texture that loads, then fails.
		decoder.hold = true;
		var late = resources.loadImageData("wall.png");
		var textured = resources.createMaterial3d();
		textured.resource.imageHandle = late;
		models[2].materialHandle = textured;
		draws = drawn();
		check(Lambda.count(draws, d -> d.instanceCount == 1 && d.count == 36) == 1, "a surface whose texture loads isn't drawn");
		decoder.hold = false;
		frame();
		draws = drawn();
		check(Lambda.count(draws, d -> d.count == 36) == 2, "it is drawn once its texture is ready");
		var bad = resources.loadImageData("bad.png");
		for (_ in 0...3)
			frame();
		textured.resource.imageHandle = bad;
		draws = drawn();
		var failedDraw:Dynamic = Lambda.find(draws, d -> d.count == 36 && d.instanceCount == 1 && imageOf(d) != imageOf(bluePass));
		check(failedDraw != null
			&& graphics.textures.get(imageOf(failedDraw)).width == 1, "a surface whose texture failed is drawn with a 1x1 texture");
		var failedProgram = app.renderer.installedModelPass.failedProgram;
		check(failedProgram != null && failedDraw.pipeline.shader == failedProgram.handle,
			"a surface whose texture failed is drawn through the failed program: its magenta texel alone, unlit and untinted");
		check(Lambda.count(draws, d -> d.pipeline.shader == failedProgram.handle) == 2, "the file's part whose image is missing is drawn through it too");
	}

	static function steps():Void {
		var scene = new ModelScene();
		var model:Model3d = null;
		scene.onEnter = s -> {
			model = s.world.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
			model.transform.position.set(0, 0, -10);
		};
		scene.onStep = s -> model.transform.position.x += 1;
		started(scene);
		app.steps.reset();
		system.now += .25;
		graphics.forget();
		app.frame();
		var draws = modelDraws();
		check(draws.length == 1 && near(recordX(draws[0], 0), model.transform.position.x - .5),
			'a model moved in fixed steps is drawn between its last two steps (${recordX(draws[0], 0)})');
	}

	static function replacement():Void {
		var scene = new ModelScene();
		var data:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> data = app.resources.loadModelData("parts.gltf");
		started(scene);
		var model = scene.world.root.add(new Model3d(data));
		model.transform.position.set(0, 0, -3);
		var meshHandle = model.meshes[0].meshHandle;
		var materialHandle = model.meshes[0].materialHandle;
		var material = materialHandle.resource;
		material.color = 0xff00ffff;
		drawn();
		var meshBuffers = [for (d in modelDraws()) d.buffers[0]];
		app.assets.notifyChanged("parts.gltf");
		for (_ in 0...4)
			frame();
		check(model.meshes[0].meshHandle == meshHandle && model.meshes[0].materialHandle == materialHandle,
			"a changed file's meshes and materials retain their handles");
		check(materialHandle.resource == material && material.color == 0xffff0000, "a material is read again from the file in place");
		var draws = drawn();
		check(draws.length == 2 && meshBuffers.indexOf(draws[0].buffers[0]) < 0, "the mesh's GPU copy is created again from the new mesh");
		files.files.set("parts.gltf", Bytes.ofString(gltf(3, "tex.png")));
		app.assets.notifyChanged("parts.gltf");
		for (_ in 0...4)
			frame();
		check(model.meshes.length == 3
			&& model.meshes[0].meshHandle == meshHandle, "data with another count of meshes creates the parts again");

		// A lost context: the meshes uploaded again at their next draw.
		draws = drawn();
		var before = draws[0].buffers[0];
		events.next.push(GraphicsRestored);
		draws = drawn();
		check(draws.length == 2 && draws[0].buffers[0] != before, "after a lost context the meshes are uploaded again");
	}

	// A changed file whose meshes swap their materials: each part follows its mesh's new material, unless the application replaced the
	// part's material.
	static function replacedMaterials():Void {
		var scene = new ModelScene();
		var data:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> data = app.resources.loadModelData("parts.gltf");
		started(scene);
		var a = scene.world.root.add(new Model3d(data));
		var b = scene.world.root.add(new Model3d(data));
		var parts = ModelParts.of(data.resource);
		var red = parts.materialHandles[0],
			textured = parts.materialHandles[1];
		check(a.meshes[0].materialHandle == red && a.meshes[1].materialHandle == textured, "each part has its mesh's material");
		var own = app.resources.createMaterial3d();
		b.meshes[1].materialHandle = own;
		files.files.set("parts.gltf", Bytes.ofString(gltf(2, "tex.png", true)));
		app.assets.notifyChanged("parts.gltf");
		for (_ in 0...4)
			frame();
		check(a.meshes[0].materialHandle == textured
			&& a.meshes[1].materialHandle == red, "a changed file's parts follow their meshes' new materials");
		check(b.meshes[0].materialHandle == textured && b.meshes[1].materialHandle == own, "a material the application replaced remains");
		files.files.set("parts.gltf", Bytes.ofString(gltf(2, "tex.png")));
	}

	static function fileMaterialOutsideData():Void {
		var scene = new ModelScene();
		var data:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> data = app.resources.loadModelData("parts.gltf");
		started(scene);
		var resources = app.resources;
		var file = scene.world.root.add(new Model3d(data));
		file.transform.position.set(0, 0, -3);
		drawn();
		var materialHandle = file.meshes[1].materialHandle;
		var imageHandle = materialHandle.resource.fileImageHandle;
		var imageEntry = ResourceTable.entryOf(imageHandle.toInt());
		check(imageEntry.uses == 2, "a file's image is used by its data and its material");
		// A model of another mesh drawn with the file's material, and one drawn with a copy of it, each created apart from the file's data, moved into
		// the next scene.
		var box = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var shared = Model3d.fromMesh(box, materialHandle);
		var copyHandle = resources.cloneMaterial3d(materialHandle);
		var copied = Model3d.fromMesh(box, copyHandle);
		check(imageEntry.uses == 3, "a copy of a file's material retains the file's image, not the data");
		var next = new ModelScene();
		next.onEnter = s -> {
			s.world.camera.transform.position.set(0, 0, 0);
			s.world.root.add(shared).transform.position.set(-1, 0, -5);
			s.world.root.add(copied).transform.position.set(1, 0, -5);
		};
		app.changeScene(next);
		for (_ in 0...4)
			frame();
		check(app.scene == next && refused(() -> data.ready), "the file's data is released with its scene");
		check(materialHandle.ready && imageHandle.ready && imageEntry.uses == 2,
			"the file's material and its image outlive the data while a model uses the material");
		var draws = drawn();
		check(draws.length == 2, 'both models are drawn after the data\'s release (${draws.length} draws)');
		var texture:Int = imageOf(draws[0]);
		check(imageOf(draws[1]) == texture && graphics.textures.exists(texture) && graphics.textures.get(texture).width == 2,
			"each is drawn with the file's image, its GPU copy retained");
		// A lost context: the image decoded again from the file's bytes the resource retains.
		events.next.push(GraphicsRestored);
		frame();
		frame();
		draws = drawn();
		check(draws.length == 2
			&& graphics.textures.get(imageOf(draws[0])).width == 2, "after a lost context the image is decoded and drawn again");
		texture = imageOf(draws[0]);
		shared.dispose();
		check(refused(() -> materialHandle.ready) && imageHandle.ready, "the file's material is released with its last model, the copy's image retained");
		copied.dispose();
		check(refused(() -> imageHandle.ready) && !graphics.textures.exists(texture),
			"the image and its GPU copy are released with the last material using it");
	}

	// A model mirrored by a negative scale is drawn with the other winding as its front faces, in a run of its own; the others of its
	// mesh and material remain one instanced draw.
	static function mirrored():Void {
		var scene = new ModelScene();
		started(scene);
		var resources = app.resources;
		var box = resources.createMeshData(MeshData.fromBox(1, 1, 1));
		var material = resources.createMaterial3d();
		for (x in [-2., 0, 2])
			scene.world.root.add(Model3d.fromMesh(box, material)).transform.position.set(x, 0, -6);
		var mirror = scene.world.root.add(Model3d.fromMesh(box, material));
		mirror.transform.position.set(0, 2, -6);
		mirror.transform.scale.set(-1, 1, 1);
		var draws = drawn();
		check(draws.length == 2, 'a mirrored model is drawn apart from the others of its mesh and material (${draws.length} draws)');
		var plain = draws[0].instanceCount == 3 ? draws[0] : draws[1],
			flipped = plain == draws[0] ? draws[1] : draws[0];
		check(plain.instanceCount == 3 && flipped.instanceCount == 1, "the models that aren't mirrored remain one instanced draw");
		check(plain.pipeline.cull == helix.platform.CullFace.Back
			&& !plain.pipeline.clockwise
			&& flipped.pipeline.cull == helix.platform.CullFace.Back
			&& flipped.pipeline.clockwise,
			"a mirrored model's front faces are those wound the other way");
		mirror.transform.scale.set(-1, -1, 1);
		draws = drawn();
		check(draws.length == 1 && draws[0].instanceCount == 4, "a scale negative along two axes isn't mirrored");
	}

	// The renderer's typed sort: short and long ranges sorted, equal keys in their order, a range within an array alone.
	static function indexSort():Void {
		var random = new helix.math.Random(7);
		for (count in [1, 2, 11, 12, 13, 100, 1000]) {
			var keys = [for (_ in 0...count) random.nextInt(10)];
			var indices = [-1].concat([for (i in 0...count) i]).concat([-2]);
			new KeyOrder(keys).sort(indices, 1, count + 1);
			var sorted = indices[0] == -1 && indices[count + 1] == -2;
			for (i in 2...count + 1) {
				var a = indices[i - 1], b = indices[i];
				if (keys[a] > keys[b] || keys[a] == keys[b] && a > b)
					sorted = false;
			}
			check(sorted, 'a range of $count indices is sorted by its keys, equal keys in their order');
		}
	}

	static function bounds():Void {
		var resources = app.resources;
		var model = Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(2, 2, 2)));
		model.transform.position.set(10, 0, 0);
		var box = model.computeBounds();
		check(box != null && near(box.minX, 9) && near(box.maxX, 11) && near(box.maxY, 1), "a model's bounds are its mesh's in the world");
		var parent = new Node3d();
		parent.add(model);
		parent.transform.position.set(0, 5, 0);
		var all = parent.computeBounds(new Aabb3d());
		check(all != null && near(all.minY, 4), "a parent's bounds contain its models'");
	}

	// The application ended with resources that retain others retained past its last scene: an image and a material using it, both
	// created before the first scene (retained), and a model created from a file and never added to a tree (unplaced). The resources are
	// released without a failure, and the saves are written. A scene whose exit fails (exitFails) doesn't prevent the rest of the end:
	// the saves are written, and the failure is thrown once they are.
	static function ending(retained:Bool, unplaced:Bool, exitFails = false):Void {
		var scene = new ModelScene();
		if (exitFails)
			scene.onExit = s -> throw "the exit fails";
		var data:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> data = app.resources.loadModelData("parts.gltf");
		if (unplaced)
			scene.onEnter = s -> check(new Model3d(data).meshes.length == 2, "a model outside the tree has its parts");
		Application.createPlatform = fakes;
		app = new Application({title: "Ending", designWidth: 100, designHeight: 75});
		var resources = app.resources;
		var image:ResourceHandle<helix.services.images.ImageData> = ResourceHandle.none;
		var material:ResourceHandle<Material3d> = ResourceHandle.none;
		if (retained) {
			image = resources.loadImageData("wall.png");
			material = resources.createMaterial3d();
			material.resource.imageHandle = image;
		}
		app.start(scene);
		for (_ in 0...6)
			frame();
		check(app.scene == scene && (!retained || image.ready), "the scene is entered and the image retained");
		app.saves.setInt("best", 9);
		app.quit();
		var failure:String = null;
		try
			frame()
		catch (e:Dynamic)
			failure = Std.string(e);
		check(failure == null, 'the application ends without a failure ($failure, retained $retained, unplaced $unplaced)');
		for (_ in 0...8)
			app.pollWrites();
		check(refused(app.dispose) == exitFails, "a failure of the end is thrown once the saves are written");
		check(saveFiles.files.exists("saves.json")
			&& saveFiles.files.get("saves.json").toString().indexOf("9") >= 0, "the saves are written");
		check((!retained || refused(() -> material.ready) && refused(() -> image.ready))
			&& refused(() -> data.ready), "every resource is released");
	}

	// An image in a file of its own that several models' files name.
	static function sharedImages():Void {
		var scene = new ModelScene();
		var one:ResourceHandle<ModelData> = ResourceHandle.none,
			two:ResourceHandle<ModelData> = ResourceHandle.none;
		scene.onPreload = s -> {
			files.files.set("one/a.gltf", Bytes.ofString(gltf(2, "../tex.png")));
			files.files.set("two/b.gltf", Bytes.ofString(gltf(2, "../one/../tex.png")));
			one = app.resources.loadModelData("one/a.gltf");
			two = app.resources.loadModelData("two/b.gltf");
		};
		started(scene);
		var handle = ModelParts.of(one.resource).imageHandles[0];
		var entry = ResourceTable.entryOf(handle.toInt());
		check(handle != ResourceHandle.none && ModelParts.of(two.resource).imageHandles[0] == handle && decoder.requestCount == 1,
			"two models that load at once have one image, by where its path leads, decoded once");
		check(entry.uses == 4, 'each data and each material that has it uses it (${entry.uses})');
		var third = app.resources.loadModelData("parts.gltf");
		for (_ in 0...4)
			frame();
		check(ModelParts.of(third.resource).imageHandles[0] == handle && entry.uses == 6 && decoder.requestCount == 1,
			"a model loaded later has it too, without another decode");
		for (i => data in [one, two, third])
			scene.world.root.add(new Model3d(data)).transform.position.set(i - 1, 0, -4);
		drawn();
		var textures = [
			for (d in modelDraws())
				imageOf(d)
		];
		var first = textures.filter(t -> t != textures[0]);
		check(textures.length == 6
			&& (first.length == 3 && first[0] == first[1] && first[1] == first[2]), 'their surfaces draw one texture ($textures)');

		// Its file changed: the image replaced under its handle, for each of them.
		files.files.set("tex.png", Bytes.ofString("8x8 ffffffff"));
		app.assets.notifyChanged("tex.png");
		for (_ in 0...4)
			frame();
		check(handle.resource.width == 8 && entry.uses == 6, "a changed image is loaded again under its handle");
		var before = first[0];
		drawn();
		check(!graphics.textures.exists(before), "and its copy on the GPU replaced");
		app.assets.notifyChanged("one/a.gltf");
		for (_ in 0...4)
			frame();
		check(ModelParts.of(one.resource).imageHandles[0] == handle && entry.uses == 6 && handle.resource.width == 8,
			'a model loaded again has the same image, its uses as they were (${entry.uses})');
		files.files.set("one/a.gltf", Bytes.ofString(gltf(2, "../wall.png")));
		app.assets.notifyChanged("one/a.gltf");
		for (_ in 0...4)
			frame();
		check(ModelParts.of(one.resource).imageHandles[0] != handle && entry.uses == 4 && handle.resource.width == 8,
			"one that names another image leaves the others theirs");

		// The images a file of animations names are left out.
		var decodes = decoder.requestCount;
		files.files.set("clips.gltf", Bytes.ofString(gltf(2, "missing.png")));
		var clips = app.resources.loadAnimationData("clips.gltf");
		for (_ in 0...4)
			frame();
		check(clips.ready && decoder.requestCount == decodes, "a file of animations doesn't load the images it names");

		// Released with the last that uses it, and loaded again by the next.
		app.changeScene(new ModelScene());
		for (_ in 0...4)
			frame();
		check(refused(() -> handle.ready), "the image is released with the last of its models");
		var again = app.resources.loadModelData("two/b.gltf");
		for (_ in 0...4)
			frame();
		check(ModelParts.of(again.resource).imageHandles[0].ready && decoder.requestCount == decodes + 1, "and loaded again by the next");

		// An image that can't be read, requested by two at once and by one later.
		files.files.set("c.gltf", Bytes.ofString(gltf(2, "absent.png")));
		files.files.set("d.gltf", Bytes.ofString(gltf(2, "absent.png")));
		var c = app.resources.loadModelData("c.gltf"),
			d = app.resources.loadModelData("d.gltf");
		for (_ in 0...4)
			frame();
		check(c.ready
			&& d.ready
			&& ModelParts.of(c.resource).imageHandles[0] == ResourceHandle.none, "models whose image can't be read load without it");
		files.files.set("absent.png", Bytes.ofString("2x2"));
		files.files.set("e.gltf", Bytes.ofString(gltf(2, "absent.png")));
		var e = app.resources.loadModelData("e.gltf");
		for (_ in 0...4)
			frame();
		check(ModelParts.of(e.resource).imageHandles[0].ready, "and the next model loads it once it is there");
	}

	static function main():Void {
		installation();
		materials();
		fileParts();
		drawing();
		steps();
		replacement();
		replacedMaterials();
		sharedImages();
		fileMaterialOutsideData();
		bounds();
		indexSort();
		mirrored();
		ending(false, true);
		ending(true, false);
		ending(true, true, true);
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
