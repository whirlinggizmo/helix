import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Decal3d;
import helix.gyre.LightVolume3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.Node3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.PointLight3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.Sprite3d;
import helix.gyre.Trail3d;
import helix.gyre.UiModel3d;
import helix.gyre.renderer.Program;
import helix.services.assets.FileSystemSource;

/** Checks `Scene.compileShaders` over the platform's fakes and a stand-in GPU that records the programs created: a call before the scene is
	played refused; each program created once, from hidden nodes too; the 3D layers not drawn until every program is ready, and the
	layers visible again after; the progress from 0 to 1, which never decreases; `completed` called once, a second call's too; a model that loads
	waited for; a scene left while it compiles; and, for scenes of every kind of node, lit without a casting light, by a few and by many, with decals of
	each quality, a light volume, surface shaders and skinned models, every program created before what was hidden is shown and drawn. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class SceneShadersTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model()));
		files.files.set("tex.png", Bytes.ofString("2x2 ff00ff00"));
		files.files.set("late.gltf", Bytes.ofString(SkinnedFiles.model(false)));
		var window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		return {
			window: window,
			events: new FakeEvents(),
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: new PaintedDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	static function frame():Void {
		graphics.forget();
		system.now += 1 / 60;
		app.frame();
	}

	static function started(quality = helix.gyre.DecalQuality.Full):LayeredScene {
		app = new Application({
			title: "Shaders",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		app.graphicsSettings.decalQuality = quality;
		var scene = new LayeredScene();
		app.start(scene);
		for (_ in 0...4)
			frame();
		scene.world.camera.transform.position.set(0, 0, 12);
		return scene;
	}

	static function created():Int
		return Lambda.count(graphics.shaders);

	static function box(?material:ResourceHandle<Material3d>):Model3d
		return Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1)), material);

	// The lit models' draws of the last frame.
	static function models():Int
		return [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d].length;

	// A scene of every kind of node under a hidden one, compiled, then shown: it is drawn without creating another program.
	static function complete(name:String, casterCount:Int, quality:helix.gyre.DecalQuality, volume:Bool):Void {
		var scene = started(quality), root = scene.world.root;
		var hidden = root.add(new Node3d());
		hidden.visible = false;
		var image = app.resources.loadImageData("tex.png");
		var flash = app.resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
		var sway = app.resources.createShader(Material3d.compileSurface("shaders/sway.glsl"));
		var materials = [
			for (kind in 0...7) {
				var handle = kind == 4 ? app.resources.createMaterial3d(flash) : kind == 5 ? app.resources.createMaterial3d(sway) : app.resources.createMaterial3d();
				var material = handle.resource;
				switch kind {
					case 1:
						material.lit = false;
					case 2:
						material.normalImageHandle = image;
					case 3:
						material.blend = Alpha;
					case 6:
						material.blend = Add;
					default:
				}
				handle;
			}
		];
		var warden = app.resources.loadModelData("warden.gltf");
		for (i in 0...materials.length) {
			var still = hidden.add(box(materials[i]));
			still.transform.position.set(i - 3, 0, 0);
			var posed = hidden.add(new Model3d(warden));
			posed.transform.position.set(i - 3, -2, 0);
			if (i > 0)
				posed.materialHandle = materials[i];
			posed.animator.play("Wave");
		}
		for (material in [null, materials[4]]) {
			var sprite = hidden.add(new Sprite3d(image));
			if (material != null)
				sprite.materialHandle = material;
		}
		for (lit in [false, true]) {
			var emitter = hidden.add(new ParticleEmitter3d(10));
			emitter.lit = lit;
			emitter.name = "sparks";
		}
		var trail = hidden.add(new Trail3d(new helix.math.Vector3(), new helix.math.Vector3(0, 1, 0)));
		for (i in 0...casterCount + 1) {
			var light = hidden.add(new PointLight3d());
			light.transform.position.set(i - 3, 2, 3);
			light.castsShadows = i < casterCount;
		}
		if (quality != None) {
			var decal = hidden.add(new Decal3d(image));
			decal.width = decal.height = 6;
			decal.depth = 6;
		}
		if (volume)
			root.add(new LightVolume3d(20, 10, 20, 2)).bake();
		var shown = scene.ui.add(new UiModel3d(warden));
		shown.setRectangle(0, 0, 20, 20);

		var done = 0;
		graphics.forgetShaders();
		scene.compileShaders(() -> done++);
		for (_ in 0...20)
			frame();
		check(done == 1 && scene.shaderProgress == 1, '$name: compiled');
		check(graphics.newShaders.length > 5, '$name: its programs created, ${graphics.newShaders.length}');
		var before = created();
		hidden.visible = true;
		for (node in hidden.children)
			if (node.name == "sparks")
				(cast node : ParticleEmitter3d).burst(3, 0, 0, 0);
		for (i in 0...6) {
			trail.transform.position.x = i * .3;
			frame();
		}
		for (_ in 0...60)
			frame();
		check(models() > 10, '$name: drawn, ${models()} draws');
		var late = [
			for (handle => source in graphics.shaders)
				if (handle > 0 && graphics.newShaders.indexOf(handle) < 0) handle
		];
		check(created() == before, '$name: ${created() - before} programs created as it is drawn, after ${graphics.newShaders.length}');
	}

	static function main():Void {
		Application.createPlatform = fakes;
		var refused = try {
			new Scene().compileShaders();
			false;
		} catch (e:Dynamic)
			true;
		check(refused, "a scene that isn't played refused");

		// Two boxes, one hidden, waited for one program at a time.
		var scene = started(), world = scene.world;
		check(scene.shaderProgress == 1, "a progress of 1 before the first call");
		world.root.add(box());
		var unlit = app.resources.createMaterial3d();
		unlit.resource.lit = false;
		var behind = world.root.add(box(unlit));
		behind.visible = false;
		var before = created(), done = 0, again = 0;
		graphics.forgetShaders();
		graphics.readyShaderCount = 0;
		scene.compileShaders(() -> done++);
		check(scene.shaderProgress == 0, "a progress of 0 at the call");
		frame();
		var programs = graphics.newShaders.length;
		check(programs >= 2 && created() == before + programs, 'each program created: $programs');
		check(models() == 0 && world.visible, "the 3D layer isn't drawn, and is visible to the application");
		frame();
		check(graphics.newShaders.length == programs && done == 0, "waited for, and created once");
		graphics.readyShaderCount = 1;
		frame();
		var share = scene.shaderProgress;
		check(share > 0 && share < 1, 'a share once one is ready: $share');
		scene.compileShaders(() -> again++);
		check(done == 0, "a second call joins the first");
		graphics.readyShaderCount = programs;
		frame();
		frame();
		check(done == 1 && again == 1 && scene.shaderProgress == 1 && Program.ahead == null, "done: each completed called once");
		check(models() == 1, "the layer is drawn again");
		behind.visible = true;
		before = created();
		frame();
		check(models() == 2 && created() == before, "the hidden box shown without another program");
		scene.compileShaders(() -> done++);
		frame();
		check(done == 2, "called again with everything compiled: done at the next frame");

		// A model that loads after the call.
		graphics.readyShaderCount = 1000000;
		var late = world.root.add(new Model3d(app.resources.loadModelData("late.gltf")));
		late.animator.play("Wave");
		scene.compileShaders(() -> {
			done++;
			check(late.meshes.length > 0, "a model that loads is waited for");
		});
		for (_ in 0...10)
			frame();
		check(done == 3, "done once it has loaded");
		before = created();
		frame();
		check(created() == before, "its programs were compiled");

		// A scene left while its shaders are compiled.
		graphics.forgetShaders();
		graphics.readyShaderCount = 0;
		var fresh = app.resources.createMaterial3d(app.resources.createShader(Material3d.compileSurface("shaders/tint.glsl")));
		world.root.add(box(fresh));
		scene.compileShaders(() -> done++);
		frame();
		check(done == 3 && Program.ahead != null, "waiting for a surface shader");
		app.changeScene(new LayeredScene());
		for (_ in 0...5)
			frame();
		check(done == 3 && Program.ahead == null, "a scene that was left doesn't compile further");

		complete("without a casting light", 0, Full, false);
		complete("under a few casting lights", 2, Full, false);
		complete("under many casting lights", 6, Full, false);
		complete("with simple decals", 2, Simple, false);
		complete("in a light volume", 2, Full, true);
		complete("in a light volume under many casting lights", 6, None, true);

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
