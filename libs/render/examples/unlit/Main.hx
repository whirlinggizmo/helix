import helix.geometry.Camera3d;
import helix.geometry.Mesh3d;
import helix.math.Matrix4;
import helix.platform.IEvents;
import helix.platform.IGraphics;
import helix.platform.ISystem;
import helix.platform.IWindow;
import helix.render.Batch3d;
import helix.render.DrawList3d;
import helix.render.GpuMesh3d;
import helix.render.Material3d;
import helix.render.MeshState3d;
import helix.render.Renderer;

/** Demonstrates helix-render's 3D batch unlit: a ring of cubes as one instanced draw, each copy its own color; a large cube tinted for
	one draw, drawn over the ring with `MeshState3d` disabling its depth test; a wide line strip and thin lines; points of one pixel and
	large ones; a circle in a plane; and a grid recorded once as a `DrawList3d`, replayed each frame.

	The window, its events and the loop are the platform's, written out as an application performs them until the layer above the
	services does. Its motion follows the frame's number, a sixtieth of a second a frame, so a frame always looks alike; `-D sdl_gpu`
	(`build-native-gpu.hxml`) draws with SDL_GPU, and the `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits after that frame. */
class Main {
	static var window:IWindow;
	static var events:IEvents;
	static var graphics:IGraphics;
	static var system:ISystem;
	static var renderer:Renderer;
	static var batch:Batch3d;
	static var cube:GpuMesh3d;
	static final camera = new Camera3d();
	static final grid = new DrawList3d();
	static final white = new Material3d();
	static final over = new MeshState3d();
	static final copies = [for (_ in 0...12) new Matrix4()];
	static final colors = [for (i in 0...12) helix.math.Color.fromHsv(i * 30, .7, 1)];
	static final place = new Matrix4();
	static var frame = 0;
	static var framesLeft = -1;

	static function main():Void {
		#if js
		window = new helix.platform.adapters.window.dom.DomWindowAdapter({canvasId: "canvas"});
		events = new helix.platform.adapters.events.dom.DomEventsAdapter({canvasId: "canvas"});
		graphics = new helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter({canvasId: "canvas"});
		system = new helix.platform.adapters.system.dom.DomSystemAdapter();
		#else
		#if sdl_gpu
		window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gpu});
		graphics = new helix.platform.adapters.graphics.sdl3gpu.Sdl3GpuGraphicsAdapter();
		#else
		window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gl});
		graphics = new helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter();
		#end
		events = new helix.platform.adapters.events.sdl3.Sdl3EventsAdapter();
		system = new helix.platform.adapters.system.sdl3.Sdl3SystemAdapter();
		#end
		window.title = "helix-render: unlit 3D";
		setup();
		#if js
		var frame:Float->Void = null;
		frame = _ -> if (tick()) js.Browser.window.requestAnimationFrame(frame) else dispose();
		js.Browser.window.requestAnimationFrame(frame);
		#else
		while (tick()) {}
		dispose();
		#end
	}

	/** Creates the renderer, its batch, the cube, the materials and the grid. */
	static function setup():Void {
		var frames = system.getOption("quit_after_frame");
		if (frames != null)
			framesLeft = Std.parseInt(frames);
		renderer = new Renderer(graphics);
		batch = new Batch3d(renderer);
		cube = renderer.createMesh(Mesh3d.fromBox(1, 1, 1));
		// Unlit, as stored: colors arrive as provided.
		white.shading = Unlit;
		white.colorSpace = Srgb;
		white.toneMapped = false;
		over.depthTest = Off;
		grid.drawGrid(21, 1, 0xff304050);
		grid.drawAxes(new Matrix4(), 2);
		camera.transform.position.set(0, 6, 10);
		camera.transform.lookAt(0, 0, 0);
	}

	/** Executes one frame; false once the application should stop. */
	static function tick():Bool {
		events.poll();
		for (event in events.events)
			switch event {
				case CloseRequested | GraphicsLost:
					return false;
				case _:
			}
		var t = frame++ / 60;
		for (i in 0...copies.length) {
			var a = i * Math.PI * 2 / copies.length + t * .5;
			Matrix4.fromScale(.6, .6, .6, copies[i]).appendTranslation(Math.cos(a) * 4, .3, Math.sin(a) * 4, copies[i]);
		}
		renderer.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff101418);
		batch.begin(camera);
		batch.drawList(grid, Matrix4.fromTranslation(0, 0, 0, place));
		batch.drawMeshInstanced(cube, white, copies, colors);
		// Drawn over the ring, its depth not tested, tinted half grey.
		batch.drawMesh(cube, white, Matrix4.fromRotation(0, 1, 0, t, place).appendTranslation(0, 1, 0, place), null, null, 0xff808080, over);
		batch.drawLines([-4, 2, -4, 4, 2, -4, 4, 2, 4, -4, 2, 4], 0xffffc040, null, 6, true);
		batch.drawLine(-5, 0, 5, 5, 0, -5, 0xffffffff);
		batch.drawPoints([-3, 3, 0, 0, 3.5, 0, 3, 3, 0], 0xff40ff80);
		batch.pointSize = 12;
		batch.drawPoints([-3, 4, 0, 3, 4, 0], 0xffff4080);
		batch.resetState();
		batch.fillCircle(0, 0, 1.5, 0x8040c0ff, Matrix4.fromRotation(1, 0, 0, -Math.PI / 2, place).appendTranslation(0, .01, 0, place));
		batch.end();
		renderer.endFrame();
		if (framesLeft == 1)
			Screenshot.save(graphics, system);
		graphics.present();
		return framesLeft < 0 || --framesLeft > 0;
	}

	/** Frees what was created: the renderer frees the cube it still retains. */
	static function dispose():Void {
		renderer.dispose();
		graphics.dispose();
		events.dispose();
		if (window.canClose())
			window.close();
	}
}
