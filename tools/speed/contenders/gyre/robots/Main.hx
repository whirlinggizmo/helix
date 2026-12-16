import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.services.models.ModelData;

/**
	raylib's models_animation, many at once, on Gyre, for tools/gen_speed.py: N robots (count=N run option), each a `Model3d` of one
	robot.glb playing its first animation (Robot_Dance) at its own time, five frames of 60 a second after the one before, as
	helix-raylib's contender poses them, in a grid seen from above at 1280 by 720. It draws 120 frames to warm up and times 600, then
	prints one JSON line. The robots are lit by the default sun.
**/
class Main {
	static function main():Void {
		// Natively unpaced, as every contender is timed: presenting doesn't wait for the display.
		new Application({
			title: "gyre robots",
			designWidth: 1280,
			designHeight: 720,
			resizable: false,
			vsync: false
		}).run(new RobotsScene());
	}
}

/** The scene: the grid of robots, each playing at its own time, and the frames timed. */
class RobotsScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	var robot:ResourceHandle<ModelData> = ResourceHandle.none;
	var count = 100;
	var frame = -1;
	var firstFrameMs = 0.;
	var last = 0.;
	final deltas:Array<Float> = [];
	var done = false;

	/** Creates the scene, cleared to raylib's RAYWHITE. */
	public function new() {
		super();
		background = 0xfff5f5f5;
	}

	static function emit(line:String):Void {
		#if js
		js.Browser.console.log(line);
		#else
		Sys.println(line);
		#end
	}

	static function wallMs():Float {
		#if js
		return js.Browser.window.performance.now();
		#else
		return Sys.time() * 1000;
		#end
	}

	override public function preload(resources:Resources):Void {
		robot = resources.loadModelData("robot.glb");
	}

	override public function enter():Void {
		addSceneLayer(world);
		count = application.config.getInt("count", 100);
		var columns = Math.ceil(Math.sqrt(count));
		var width = columns * 4.0;
		world.camera.transform.position.set(0, .9 * width, .9 * width);
		world.camera.transform.lookAt(0, 1.5, 0);
		world.camera.far = 4 * width + 100;
		for (i in 0...count) {
			var model = world.root.add(new Model3d(robot));
			model.transform.position.set(((i % columns) - (columns - 1) / 2) * 4, 0, (Std.int(i / columns) - (columns - 1) / 2) * 4);
			var base = model.animator.base;
			base.play(model.animations.animationNames[0], 0);
			base.time = (i * 5 % 120) / 60;
		}
	}

	override public function update(delta:Float):Void {
		if (done)
			return;
		var target = #if js "page" #else "native-gl" #end;
		var now = wallMs();
		if (frame >= 0)
			deltas.push(now - last);
		last = now;
		frame++;
		if (frame == 0)
			firstFrameMs = wallMs();
		if (deltas.length == 120 + 600) {
			var timed = deltas.slice(120);
			var sorted = timed.copy();
			sorted.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
			var sum = 0.0;
			for (d in timed)
				sum += d;
			var mean = sum / timed.length;
			emit('{"contender":"gyre","target":"$target","count":$count,"mean_ms":$mean,"median_ms":${sorted[300]},"p95_ms":${sorted[570]},"fps":${1000 / mean},"first_frame_ms":$firstFrameMs}');
			done = true;
			application.quit();
		}
	}
}
