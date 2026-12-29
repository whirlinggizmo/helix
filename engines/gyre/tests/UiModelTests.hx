import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.UiModel3d;
import helix.gyre.UiNode;
import helix.gyre.renderer.UiModels;
import helix.platform.Blend;
import helix.services.assets.FileSystemSource;

/** Checks the models in the UI (`UiModel3d`) over the platform's fakes and a stand-in GPU that records its draws: a model drawn once, over a
	clear image of the node's size on the screen, before the screen's pass, then its image alone each frame; drawn again at `redraw`, at
	another size, after a lost context and once what is added to it has loaded; a live one drawn each frame, into an image with its own depth
	and samples; the camera placed so that the model fits, and left where it is when it isn't framed; a place in the node projected through the
	layer's camera; a node that isn't visible not drawn; an opacity; the layer in the scene while its node is; and the images disposed. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class UiModelTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-3):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var window:FakeWindow;
	static var app:Application;

	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		window = new FakeWindow();
		window.logicalWidth = 200;
		window.logicalHeight = 150;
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

	// A frame, what it requested of the GPU recorded alone.
	static function frame():Void {
		graphics.forget();
		system.now += 1 / 60;
		app.frame();
	}

	// How many of the last frame's lines start with a text.
	static function lines(start:String):Int
		return [for (line in graphics.log) if (StringTools.startsWith(line, start)) line].length;

	// The last frame's draws of an image.
	static function drawsOf(image:Int):Array<Dynamic>
		return [for (d in graphics.draws) if (d.textures.indexOf(image) >= 0) d];

	static function shape(width:Float, height:Float, depth:Float):Model3d
		return Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(width, height, depth)));

	// A node with a box, as one whose model's file is a box has.
	static function boxed(parent:UiNode, width:Float, height:Float, depth:Float):UiModel3d {
		var node = parent.add(new UiModel3d(ResourceHandle.none));
		node.model.add(shape(width, height, depth));
		return node;
	}

	static function main():Void {
		Application.createPlatform = fakes;
		app = new Application({
			title: "Models in the UI",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		var scene = new LayeredScene();
		app.start(scene);
		for (_ in 0...4)
			frame();
		var scale = window.framebufferWidth / 100;

		// Drawn once: into the shared image, then copied into its own at the node's size on the screen, before the screen's pass.
		var item = boxed(scene.ui, 1, 3, 1);
		check(!item.live && item.framed && item.margin == .07 && item.image == 0, "a node's defaults");
		item.setRectangle(10, 5, 20, 40);
		frame();
		var image = item.image;
		var size = graphics.textures.get(image);
		check(size != null
			&& size.width == Math.round(20 * scale)
			&& size.height == Math.round(40 * scale), "the image is as large as the node on the screen");
		check(graphics.log.indexOf('target $image ${size.width} ${size.height} samples 0') >= 0
			&& lines('target ') == 2
			&& lines('begin target') == 2,
			"drawn into a shared image with samples, and copied into its own without");
		check(graphics.log.indexOf('begin target $image clear 0 0 0 0') < graphics.log.indexOf('end screen')
			&& graphics.log.indexOf('begin target $image clear 0 0 0 0') >= 0,
			"over a clear image, before the screen's pass");
		var shown = drawsOf(image);
		var blend:Blend = shown[0].pipeline.blend;
		check(shown.length == 1 && blend.colorSource == One && blend.colorDestination == OneMinusSourceAlpha,
			"the image drawn over the UI, its colors multiplied by its alpha already");
		frame();
		check(lines('begin target') == 0 && drawsOf(image).length == 1, "the next frame draws the image alone");
		check(lines('dispose texture') == 1, "the shared image is disposed once a frame doesn't draw into it");

		// The camera: the whole box fits inside the margin, its height being what fills the node.
		var top = item.layer.camera.project(0, 1.5, .5),
			bottom = item.layer.camera.project(0, -1.5, .5);
		check(near(top.y, 5 + 40 * .07, .01) && near(bottom.y, 45 - 40 * .07, .01) && near(top.x, 20, .01),
			'the box fits the node inside its margin, projected in design pixels: ${top.y}, ${bottom.y}');
		item.margin = .8;
		check(item.margin == .45, "a margin clamped");
		item.margin = 0;
		frame();
		check(lines('begin target') == 2
			&& near(item.layer.camera.project(0, 1.5, .5).y, 5, .01), "a margin set: drawn again without one");
		var wide = boxed(scene.ui, 4, 1, 1);
		wide.setRectangle(40, 5, 20, 40);
		frame();
		check(near(wide.layer.camera.project(2, 0, .5).x, 60 - 20 * .07, .01), "a wide box fits by its width");

		// Drawn again: at redraw, at another size, and with what was added once it is there.
		frame();
		item.model.tint = 0xffff0000;
		frame();
		check(lines('begin target') == 0, "a change isn't drawn by itself");
		item.redraw();
		frame();
		check(lines('begin target') == 2 && item.image == image, "redraw: drawn again into the same image");
		item.width = 30;
		frame();
		check(item.image != image && graphics.textures.get(item.image).width == Math.round(30 * scale) && !graphics.textures.exists(image),
			"another size: another image, the last one disposed");
		image = item.image;

		// Not framed: the camera stays where the application places it.
		item.framed = false;
		item.layer.camera.transform.position.set(1, 2, 30);
		frame();
		check(lines('begin target') == 2
			&& item.layer.camera.transform.position.z == 30, "not framed: drawn from the application's place");
		item.framed = true;

		// Not visible: not drawn, and in the scene. Shown again, its image is still there.
		frame();
		item.visible = false;
		item.redraw();
		frame();
		check(lines('begin target') == 0 && drawsOf(image).length == 0 && item.layer.scene == scene, "not visible: not drawn");
		item.visible = true;
		item.opacity = .5;
		frame();
		check(lines('begin target') == 2 && drawsOf(image).length == 1, "visible again: drawn");
		var faded = drawsOf(image)[0];
		var records:haxe.io.Bytes = faded.instances,
			offsets:Array<Int> = faded.bufferOffsets,
			first:Int = faded.firstInstance;
		var color = records.getInt32(offsets[1] + first * 52 + 48);
		check(color == 0x80808080, 'an opacity of a half multiplies the color and the alpha: ${StringTools.hex(color)}');
		item.opacity = 1;

		// Live: each frame, into an image with samples of its own.
		wide.live = true;
		frame();
		var own = wide.image;
		check(lines('begin target $own') == 1
			&& lines('target $own') == 1
			&& StringTools.endsWith(Lambda.find(graphics.log, line -> StringTools.startsWith(line, 'target $own')), "samples 4"),
			"live: an image with samples of its own");
		frame();
		check(lines('begin target $own') == 1 && lines('begin target') == 1 && lines('target ') == 0, "drawn each frame, the still one not");
		wide.live = false;
		frame();
		frame();
		check(lines('begin target') == 0 && !graphics.textures.exists(own), "not live any more: its image with samples disposed");

		// A lost context.
		graphics.loseContext();
		app.renderer.restored();
		frame();
		check(lines('begin target') == 4, "after a lost context: each drawn again");

		// Removed and disposed.
		scene.ui.remove(item);
		frame();
		check(item.layer.scene == null && wide.layer.scene == scene, "a node removed: its layer leaves the scene");
		scene.ui.add(item);
		frame();
		check(item.layer.scene == scene && lines('begin target') == 0, "added again: shown from its image");
		image = item.image;
		item.dispose();
		check(item.layer.root.disposed && item.model.disposed, "disposed with its layer's nodes");
		frame();
		check(!graphics.textures.exists(image), "its image disposed at the next frame");

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
