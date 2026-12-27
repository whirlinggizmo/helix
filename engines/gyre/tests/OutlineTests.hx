import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.SceneLayer2d;
import helix.gyre.SceneLayer3d;
import helix.gyre.renderer.ModelPass;
import helix.gyre.renderer.Outlines;
import helix.gyre.renderer.Program;
import helix.gyre.renderer.Renderer;
import helix.services.assets.FileSystemSource;

/** Checks the models' outlines (`Model3d.outlineColor`, `Model3d.outlineWidth`) over the platform's fakes and a stand-in GPU that records its
	draws: their defaults and clamps; a layer drawn as before while its models aren't outlined; the mask of an outlined one, with the parts that may be
	in front of it and without those that can't; the rectangle and the line drawn over the screen; a mask for each width and opacity; and a model
	hidden, disposed or in a hidden node. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class OutlineTests {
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
		app = new Application({title: "Outlines", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		return scene;
	}

	// An empty 3D layer added to a scene.
	static function boxes(scene:Scene):SceneLayer3d {
		var layer = scene.addSceneLayer(new SceneLayer3d());
		layer.camera.transform.position.set(0, 0, 0);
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

	// A box of a mesh and a material of its own, added to a layer.
	static function box(layer:SceneLayer3d, x:Float, y:Float, z:Float):Model3d {
		var model = layer.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
		model.transform.position.set(x, y, z);
		return model;
	}

	static function near4(p:Program, name:String, wanted:Array<Float>):Bool {
		for (i in 0...4)
			if (!near(p.blockOf(name).getFloat(p.offsetOf(name) + i * 4), wanted[i], 1e-3))
				return false;
		return true;
	}

	static function defaults():Void {
		var scene = started();
		var layer = boxes(scene);
		var model = box(layer, 0, 0, -5);
		check(model.outlineColor == 0 && model.outlineWidth == 2 && Renderer.useOutlines == null, "a model isn't outlined by default");
		model.outlineWidth = 100;
		check(model.outlineWidth == 16, "the width is clamped to 16");
		model.outlineWidth = Math.NaN;
		check(model.outlineWidth == 0, "and to 0");
		model.outlineWidth = 2;
		check(drawn() == "screen( 1 )" && app.renderer.drawLayers == null, "without an outline, the box is drawn straight to the screen");
		model.outlineColor = 0x00ff0000;
		check(drawn() == "screen( 1 )", "a clear color isn't an outline");
	}

	static function mask():Void {
		var scene = started();
		var layer = boxes(scene);
		var model = box(layer, 0, 0, -5);
		var front = box(layer, .2, 0, -3),
			behind = box(layer, .2, 0, -9),
			beside = box(layer, 3, 0, -5);
		model.outlineColor = 0xffff0000;
		var line = drawn();
		check(line == "new 100x75x1 target( 4 ) new 100x75x4 target( 2 ) screen( 2 )",
			'the layer is drawn into an image, the outlined box and the one in front of it into a mask, then the image and the line ($line)');
		var outlines = Outlines.installed;
		check(outlines.maskCount == 1
			&& near4(outlines.program, "gyreMask", [0, 0, 0, 0]), "the box in front, drawn after it, is clear in the mask");
		var r = outlines.rectangles;
		check(r[0] > 0 && r[1] > 0 && r[2] < 100 && r[3] < 75 && near(r[0] + r[2], 100, 2) && near(r[1] + r[3], 75, 2),
			'the line is drawn over a rectangle around the box ($r)');
		check(near4(outlines.line.program, "outlineLine", [1 / 100, 1 / 75, 2, 1]), "at its width");
		check(drawn() == "target( 4 ) target( 2 ) screen( 2 )", "the images are retained");
		front.visible = behind.visible = beside.visible = false;
		check(drawn() == "target( 1 ) target( 1 ) screen( 2 )", "without another box, the mask has the outlined one alone");
		check(near4(outlines.program, "gyreMask", [1, 0, 0, 1]), "in its color");
		model.outlineColor = 0;
		check(drawn() == "screen( 1 )", "and without an outline, the layer is drawn straight to the screen again");
	}

	static function masks():Void {
		var scene = started();
		var layer = boxes(scene);
		var a = box(layer, -1, 0, -6),
			b = box(layer, 1, 0, -6),
			c = box(layer, 0, 1, -6);
		a.outlineColor = 0xffff0000;
		b.outlineColor = 0xff00ff00;
		var line = drawn();
		check(line == "new 100x75x1 target( 3 ) new 100x75x4 target( 3 ) screen( 2 )", 'two outlined boxes of one width share a mask ($line)');
		b.outlineWidth = 4;
		line = drawn();
		check(Outlines.installed.maskCount == 2 && line.split("target(").length == 4, 'a width of its own has a mask of its own ($line)');
		b.outlineWidth = 2;
		b.outlineColor = 0x8000ff00;
		drawn();
		check(Outlines.installed.maskCount == 2 && near4(Outlines.installed.line.program, "outlineLine", [1 / 100, 1 / 75, 2, 128 / 255]),
			"and an opacity of its own");
		b.outlineColor = 0;
		c.outlineColor = 0;
		app.graphicsSettings.resolutionScale = .5;
		app.graphicsSettings.msaaSampleCount = 4;
		line = drawn();
		check(line.indexOf("new 50x38x4") == 0 && line.indexOf("100x75") < 0, 'the mask is at the window\'s size, whatever the layer\'s is ($line)');
	}

	static function shown():Void {
		var scene = started();
		var layer = boxes(scene);
		var holder = layer.root.add(new helix.gyre.Node3d());
		var model = holder.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
		model.transform.position.set(0, 0, -5);
		box(layer, 2, 0, -5);
		model.outlineColor = 0xffffffff;
		check(drawn().indexOf("target(") >= 0, "a model under a node is outlined");
		holder.visible = false;
		check(drawn() == "screen( 1 )", "one in a hidden node isn't");
		holder.visible = true;
		holder.remove(model);
		check(drawn() == "screen( 1 )", "or one that isn't in the tree");
		holder.add(model);
		check(drawn().indexOf("target(") >= 0, "and is again as it is back");
		model.dispose();
		check(drawn() == "screen( 1 )" && Outlines.models.indexOf(model) < 0, "a disposed one is forgotten");
		var over = rectangle(scene);
		var other = box(layer, 0, 0, -5);
		other.outlineColor = 0xffffffff;
		var line = drawn();
		check(StringTools.endsWith(line, "screen( 3 )"), 'a layer over it is drawn over the line ($line)');
		layer.visible = false;
		check(drawn() == "screen( 1 )", "a hidden layer's isn't drawn");
		over.visible = false;
	}

	static function main():Void {
		defaults();
		mask();
		masks();
		shown();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
