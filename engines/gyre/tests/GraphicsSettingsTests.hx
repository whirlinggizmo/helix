import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Model3d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.SceneLayer2d;
import helix.gyre.SceneLayer3d;
import helix.gyre.ShadowFilter;
import helix.gyre.UiPanel;
import helix.gyre.renderer.ShadowPasses;
import helix.services.assets.FileSystemSource;

/** Checks Gyre's graphics settings over the platform's fakes and a stand-in GPU that records its draws: their defaults and clamps; the
	layers drawn straight in the screen's pass while a setting doesn't require an image; the 3D layers, and the 2D ones under them, drawn into
	an image at the resolution's scale and with the samples requested, the 2D layers over them at the window's size and the UI on the
	screen; the images created again as a setting or the window changes, and disposed; and the shadow map's size and filter. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class GraphicsSettingsTests {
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
		app = new Application({title: "Settings", designWidth: 100, designHeight: 75});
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

	static function viewports():Array<String>
		return [
			for (line in graphics.log)
				if (StringTools.startsWith(line, "viewport")) line.substr(9)
		];

	static function clamps():Void {
		started();
		var settings = app.graphicsSettings;
		check(settings.resolutionScale == 1 && settings.msaaSampleCount == 1 && settings.shadowMapSize == 2048 && settings.shadowFilter == Soft,
			"the settings' defaults");
		check(settings.maxLightsPerPixel == null, "every light that reaches a pixel lights it by default");
		check(app.renderer.drawLayers == null, "reading the settings doesn't install the images");
		settings.resolutionScale = 1;
		settings.msaaSampleCount = 1;
		check(app.renderer.drawLayers == null, "and setting their defaults doesn't");
		settings.resolutionScale = .1;
		check(settings.resolutionScale == .25, "the scale is clamped to 0.25 or more");
		settings.resolutionScale = 3;
		check(settings.resolutionScale == 2, "and to 2 or less");
		settings.resolutionScale = Math.NaN;
		check(settings.resolutionScale == .25, "a scale that isn't a number is clamped");
		check([for (n in [-1, 0, 1, 2, 3, 4, 7, 8, 100]) settings.msaaSampleCount = n].join(",") == "1,1,1,2,2,4,4,4,4",
			"the samples are rounded down to 1, 2 or 4, the most this GPU draws");
		settings.shadowMapSize = 10;
		check(settings.shadowMapSize == 256, "the shadow map's size is clamped to 256 or more");
		settings.shadowMapSize = 10000;
		check(settings.shadowMapSize == 4096, "and to 4096 or less");
		settings.maxLightsPerPixel = 0;
		check(settings.maxLightsPerPixel == 1, "the most lights a pixel is lit by is clamped to 1 or more");
		settings.maxLightsPerPixel = 8;
		check(settings.maxLightsPerPixel == 8, "a number of lights is retained");
		settings.maxLightsPerPixel = null;
		check(settings.maxLightsPerPixel == null, "and null is, for every light");
	}

	static function images():Void {
		var scene = started();
		var settings = app.graphicsSettings;
		boxes(scene);
		scene.ui.add(new UiPanel()).setRectangle(0, 0, 20, 20);
		check(drawn() == "screen( 2 )", 'a box and a panel are drawn straight to the screen (${drawn()})');
		settings.msaaSampleCount = 4;
		var line = drawn();
		check(line == "new 100x75x4 target( 1 ) screen( 2 )", 'the box is drawn into an image of 4 samples, the image and the panel on the screen ($line)');
		line = drawn();
		check(line == "target( 1 ) screen( 2 )", 'the image is retained ($line)');
		settings.resolutionScale = .5;
		line = drawn();
		check(line == "new 50x38x4 target( 1 ) screen( 2 )", 'the image is half the window\'s size ($line)');
		check(viewports()[0] == "0 0 50 38" && viewports()[viewports().length - 1] == "0 0 100 75",
			'the box is drawn in the image\'s viewport and the panel in the window\'s (${viewports()})');
		settings.msaaSampleCount = 1;
		line = drawn();
		check(line == "new 50x38x1 target( 1 ) screen( 2 )", 'a scaled image of 1 sample ($line)');
		cast(app.platform.window, FakeWindow).logicalWidth = 200;
		line = drawn();
		check(line == "new 100x38x1 target( 1 ) screen( 2 )", 'the image follows the window\'s size ($line)');
		var textures = Lambda.count(graphics.textures);
		settings.resolutionScale = 1;
		check(drawn() == "screen( 2 )", "at a scale of 1 and 1 sample the box is drawn straight to the screen again");
		check(Lambda.count(graphics.textures) == textures - 1, "and the image is disposed");
	}

	static function layers():Void {
		var scene = started();
		var settings = app.graphicsSettings;
		rectangle(scene);
		var middle = boxes(scene);
		var over = rectangle(scene);
		check(drawn() == "screen( 4 )", 'the layers are drawn straight to the screen, the depth cleared under the box (${drawn()})');
		settings.resolutionScale = .5;
		var line = drawn();
		check(line == "new 50x38x1 target( 3 ) screen( 2 )", 'the rectangle under the box is in its image, the one over it on the screen ($line)');
		settings.msaaSampleCount = 4;
		line = drawn();
		check(line == "new 50x38x4 target( 3 ) new 100x75x4 target( 2 ) screen( 1 )",
			'with several samples, the rectangle over the box is drawn over the first image, into one of the window\'s size ($line)');
		settings.resolutionScale = 1;
		line = drawn();
		check(line == "new 100x75x4 target( 4 ) screen( 1 )", 'at a scale of 1, the layers are drawn into one image ($line)');
		settings.resolutionScale = .5;
		settings.msaaSampleCount = 1;
		over.visible = false;
		line = drawn();
		check(line == "new 50x38x1 target( 3 ) screen( 1 )", 'a layer that isn\'t visible isn\'t drawn ($line)');
		over.visible = true;
		middle.visible = false;
		line = drawn();
		check(line == "screen( 2 )", 'without a visible 3D layer, the 2D layers are drawn at the window\'s size ($line)');
	}

	static function shadows():Void {
		var scene = started();
		var settings = app.graphicsSettings;
		var layer = boxes(scene);
		var sun = layer.root.add(new DirectionalLight3d());
		sun.transform.lookAt(1, -2, -1);
		sun.castsShadows = true;
		graphics.forget();
		frame();
		var maps = () -> [
			for (line in graphics.log)
				if (StringTools.startsWith(line, "shadow map")) line.split(" ")[3]
		];
		check(maps().join(",") == "2048", 'the shadow map is 2048 texels wide (${graphics.log})');
		var filter = () -> {
			var draw = [for (d in graphics.draws) if (!d.pipeline.depthOnly) d][0];
			LightReadings.caster(draw, LightReadings.litOf(draw, app.renderer.installedModelPass), 0, 17);
		};
		check(filter() == 1, "its filter is Soft");
		settings.shadowMapSize = 512;
		settings.shadowFilter = Hard;
		graphics.forget();
		frame();
		check(maps().join(",") == "512" && ShadowPasses.mapSize == 512 && filter() == 0, 'the map is created again at the size set (${maps()})');
		var textures = Lambda.count(graphics.textures);
		settings.shadowFilter = Softer;
		graphics.forget();
		frame();
		check(maps().length == 0 && filter() == 2, "a filter doesn't create it again");
		check(Lambda.count(graphics.textures) == textures - 1, "the map it replaced is disposed");
	}

	static function main():Void {
		clamps();
		images();
		layers();
		shadows();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
