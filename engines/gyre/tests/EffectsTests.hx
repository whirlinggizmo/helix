import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Model3d;
import helix.gyre.PointLight3d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.SceneLayer2d;
import helix.gyre.SceneLayer3d;
import helix.gyre.UiPanel;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.Program;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.SceneEffects;
import helix.services.assets.FileSystemSource;

/** Checks the 3D layers' exposure, bloom and grading (`SceneLayer3d.exposure` to `SceneLayer3d.colorFilter`) over the platform's fakes and a
	stand-in GPU that records its draws: their defaults and clamps; a layer drawn straight in the screen's pass while its values are the
	defaults, or its exposure alone is changed; a layer with effects drawn into an image, its glow's chain of images at every window's size, and
	the image over the screen or the next image; the bloom's setting; and what the draws write in the image's alpha. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class EffectsTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-5):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75 at a pixel ratio of 1.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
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

	// One frame of a sixtieth of a second.
	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, a scene without layers entered.
	static function started():Scene {
		var scene = new Scene();
		Application.createPlatform = fakes;
		app = new Application({title: "Effects", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		return scene;
	}

	// A 3D layer of one box added to a scene.
	static function boxes(scene:Scene):SceneLayer3d {
		var layer = scene.addSceneLayer(new SceneLayer3d());
		layer.camera.transform.position.set(0, 0, 0);
		var box = layer.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
		box.transform.position.set(0, 0, -5);
		return layer;
	}

	// A 2D layer of one rectangle added to a scene.
	static function rectangle(scene:Scene):SceneLayer2d {
		var layer = scene.addSceneLayer(new SceneLayer2d());
		layer.root.add(new Rectangle2d(10, 10));
		return layer;
	}

	// The next frame as a line: each target created and pass begun, with the viewports and the draws in it as counts.
	static function drawn():String {
		graphics.forget();
		frame();
		var parts:Array<String> = [], draws = 0;
		var flush = () -> if (draws > 0) {
			parts.push('$draws');
			draws = 0;
		}
		for (line in graphics.log) {
			var words = line.split(" ");
			switch words[0] {
				case "draw":
					draws++;
				case "target":
					flush();
					parts.push('new ${words[2]}x${words[3]}x${words[5]}');
				case "begin", "end":
					flush();
					parts.push(words[0] == "end" ? ")" : words[1] == "screen" ? "screen(" : words[1] + "(");
				case _:
			}
		}
		return parts.join(" ");
	}

	// A uniform's four values in a program.
	static function values(p:Program, name:String):String
		return [
			for (i in 0...4)
				Math.round(p.blockOf(name).getFloat(p.offsetOf(name) + i * 4) * 1000) / 1000
		].join(",");

	static function defaults():Void {
		var scene = started();
		var layer = boxes(scene);
		check(layer.exposure == 0 && layer.bloomStrength == 0 && layer.bloomThreshold == 1 && layer.bloomRadius == .5 && layer.contrast == 1
			&& layer.saturation == 1 && layer.colorFilter == 0xffffffff && app.graphicsSettings.bloomEnabled,
			"the defaults");
		check(layer.effects == null && Renderer.useEffects == null, "reading them doesn't install the effects");
		layer.exposure = 100;
		check(layer.exposure == 16, "the exposure is clamped to 16");
		layer.exposure = Math.NaN;
		check(layer.exposure == -16, "one that isn't a number is clamped");
		layer.exposure = 1;
		check(drawn() == "screen( 1 )" && Renderer.useEffects == null, 'an exposure is drawn straight to the screen (${drawn()})');
		check(values(app.renderer.installedModelPass.litProgram, "gyreOutput") == "2,1,0,0", "the light is multiplied by 2 for each step");
		layer.bloomStrength = -1;
		layer.contrast = Math.NaN;
		layer.saturation = -2;
		layer.bloomThreshold = -1;
		check(layer.bloomStrength == 0 && layer.contrast == 0 && layer.saturation == 0 && layer.bloomThreshold == 0, "they are clamped to 0 or more");
		layer.bloomRadius = 2;
		check(layer.bloomRadius == 1, "and the radius to 1");
		layer.contrast = layer.saturation = 1;
		layer.bloomThreshold = 1;
		check(drawn() == "screen( 1 )" && app.renderer.drawLayers == null, "effects at their defaults don't create an image");
	}

	static function bloom():Void {
		var scene = started();
		var layer = boxes(scene);
		scene.ui.add(new UiPanel()).setRectangle(0, 0, 20, 20);
		layer.bloomStrength = .5;
		var line = drawn();
		var chain = [for (i in 0...6) 'new ${341 >> i}x${256 >> i}x0'].concat([for (i in 0...5) 'new ${341 >> i}x${256 >> i}x0']).join(" ");
		check(line == 'new 100x75x1 target( 1 ) $chain ${[for (_ in 0...11) "target( 1 )"].join(" ")} screen( 2 )',
			'the layer is drawn into an image, its glow through a chain, and both on the screen with the panel ($line)');
		var pass = app.renderer.installedModelPass, p = pass.litProgram;
		check(values(p, "gyreOutput") == "1,1,0,1", "an opaque surface writes how far past white it is");
		var effects = SceneEffects.installed;
		check(values(effects.show.program, "effectGrading") == "1,1,0.5,0", "the glow is added at its strength");
		check(effects.show.textures[effects.show.program.slotOf("bloomImage")] == effects.grown[0], "from the chain's largest image");
		check(values(effects.extract.program, "bloomRead").split(",")[2] == "1", "past the threshold");
		layer.bloomThreshold = .25;
		layer.bloomRadius = 1;
		line = drawn();
		check(line == '${[for (_ in 0...12) "target( 1 )"].join(" ")} screen( 2 )', 'the images are retained ($line)');
		check(values(effects.extract.program, "bloomRead").split(",")[2] == "0.25"
			&& values(effects.grow.program, "bloomRead").split(",")[2] == "0.9",
			"a threshold and a radius");
		app.graphicsSettings.bloomEnabled = false;
		check(drawn() == "screen( 2 )" && values(p, "gyreOutput") == "1,1,0,0", "with the setting off, the layer is drawn straight to the screen");
		layer.saturation = 0;
		line = drawn();
		check(line == "target( 1 ) screen( 2 )"
			&& values(effects.show.program, "effectGrading") == "1,0,0,0", 'and graded without a glow ($line)');
		app.graphicsSettings.bloomEnabled = true;
		cast(app.platform.window, FakeWindow).logicalWidth = 200;
		line = drawn();
		check(line.indexOf("new 683x256x0") > 0 && line.indexOf("new 200x75x1") == 0, 'the chain is as high in a wider window ($line)');
		graphics.loseContext();
		app.renderer.restored();
		line = drawn();
		check(line.indexOf("new 200x75x1") >= 0 && line.indexOf("new 683x256x0") > 0, 'and created again after a lost context ($line)');
	}

	static function grading():Void {
		var scene = started();
		var layer = boxes(scene);
		layer.contrast = 1.5;
		layer.colorFilter = 0xffff0080;
		var line = drawn();
		check(line == "new 100x75x1 target( 1 ) screen( 1 )", 'a graded layer is drawn into an image ($line)');
		check(values(SceneEffects.installed.show.program, "effectGrading") == "1.5,1,0,0"
			&& values(SceneEffects.installed.show.program, "effectFilter") == "1,0,0.216,0",
			"its contrast, and its filter in linear light");
	}

	static function layers():Void {
		var scene = started();
		rectangle(scene);
		var under = boxes(scene);
		rectangle(scene);
		var over = boxes(scene);
		rectangle(scene);
		under.saturation = .5;
		var line = drawn();
		check(line == "new 100x75x1 target( 3 ) screen( 5 )",
			'a layer with effects ends an image with the layers under it, and those over it are drawn on the screen ($line)');
		over.contrast = 2;
		line = drawn();
		check(line == "target( 3 ) new 100x75x1 target( 4 ) screen( 2 )", 'a second one is drawn over the first image, with its effects ($line)');
		app.graphicsSettings.resolutionScale = .5;
		app.graphicsSettings.msaaSampleCount = 4;
		line = drawn();
		check(line == "new 50x38x4 target( 3 ) new 50x38x4 target( 4 ) new 100x75x4 target( 2 ) screen( 1 )",
			'at the settings\' resolution and samples, and the last rectangle at the window\'s size ($line)');
		under.visible = false;
		line = drawn();
		check(line.indexOf("target( 4 )") >= 0 && line.split("target(").length == 3, 'a layer that isn\'t visible doesn\'t end one ($line)');
	}

	static function blends():Void {
		var scene = started();
		var layer = boxes(scene);
		layer.bloomStrength = 1;
		var handle = app.resources.createMaterial3d(), added = handle.resource;
		added.blend = Add;
		layer.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1)), handle)).transform.position.set(0, 0, -4);
		drawn();
		var p = app.renderer.installedModelPass.litProgram;
		check(values(p, "gyreOutput") == "1,0,0,-1", "an added surface subtracts how far past white it is");
		added.blend = Alpha;
		drawn();
		check(values(p, "gyreOutput") == "1,0,1,0", "and one blended by alpha writes its alpha");
	}

	static function toneMapping():Void {
		var scene = started();
		var layer = boxes(scene);
		var toned = () -> {
			var p = app.renderer.installedModelPass.litProgram;
			p.blockOf("gyreToned").getFloat(p.offsetOf("gyreToned"));
		};
		check(layer.toneMapping == Neutral && layer.effects == null, "a layer's light is tone mapped by default");
		drawn();
		check(toned() == 1, "and drawn so");
		layer.toneMapping = None;
		check(layer.toneMapping == None && drawn() == "screen( 1 )" && toned() == 0, "without a tone mapping, straight to the screen");
		layer.bloomStrength = 1;
		drawn();
		check(values(SceneEffects.installed.extract.program, "bloomRead").split(",")[3] == "0", "the bloom reads the light back as it was drawn");
		layer.toneMapping = Neutral;
		drawn();
		check(toned() == 1 && values(SceneEffects.installed.extract.program, "bloomRead").split(",")[3] == "1", "and with it again");
		var other = boxes(scene);
		layer.toneMapping = None;
		drawn();
		check(toned() == 1 && other.toneMapping == Neutral, "each layer has its own");
	}

	static function emission():Void {
		var scene = started();
		var layer = boxes(scene);
		var handle = app.resources.createMaterial3d(),
			bright = handle.resource;
		check(bright.emissiveIntensity == 1, "an emitted color's intensity is 1 by default");
		bright.emissive = 0xffff0000;
		bright.emissiveIntensity = 4;
		for (box in layer.root.children)
			if (Std.isOfType(box, Model3d))
				(cast box : Model3d).materialHandle = handle;
		drawn();
		var p = app.renderer.installedModelPass.litProgram;
		check(values(p, "surfaceEmissive") == "4,0,0,0", 'it multiplies the color in linear light (${values(p, "surfaceEmissive")})');
		check(app.resources.cloneMaterial3d(handle).resource.emissiveIntensity == 4, "a clone has it");
		bright.emissiveIntensity = Math.NaN;
		check(bright.emissiveIntensity == 0, "one that isn't a number is clamped");
	}

	static function main():Void {
		defaults();
		grading();
		bloom();
		layers();
		blends();
		emission();
		toneMapping();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
