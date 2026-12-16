import helix.gyre.Application;
import helix.gyre.ResourceHandle;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.SceneLayer2d;
import helix.gyre.SpriteBatch2d;
import helix.services.images.ImageData;

/**
	raylib's textures_bunnymark on Gyre, for tools/gen_speed.py: one `SpriteBatch2d` in a 2D layer whose camera isn't moved drawing
	every bunny, so a unit is a design pixel from the window's top left, each bunny a quad whose position and tint the scene writes
	into the batch's arrays, its anchor at the top left as raylib draws a texture, moved in `update`, in a design of 800 by 450. It
	spawns from run options instead of the mouse: count=N spawns N bunnies, draws 120 frames to warm up and times 600, then prints one
	JSON line. incrementCount=N starts at startCount=M bunnies (N without it) and adds N each 60 frames while those averaged 59 fps,
	printing the largest count that did. quit_after_frame=N quits after the Nth frame's update, the bunnies drawn where that frame left
	them, for comparing a picture. Every bunny starts the same from a fixed xorshift32 seed, as in the C version.
**/
class Main {
	static function main():Void {
		// Natively unpaced, as every contender is timed: presenting doesn't wait for the display.
		new Application({
			title: "gyre-2d-batch bunnymark",
			designWidth: 800,
			designHeight: 450,
			resizable: false,
			vsync: false
		}).run(new BunnyScene());
	}
}

/** The scene: the bunnies spawned, moved and bounced each frame, and the frames timed. */
class BunnyScene extends Scene {
	static var seed = 0x92D68CA2; // 2463534242

	var image:ResourceHandle<ImageData> = ResourceHandle.none;
	// The layer the batch is drawn in.
	final world = new SceneLayer2d();
	var batch:SpriteBatch2d;
	// Each bunny's position in design pixels and its speed in design pixels a frame, two values a bunny.
	final places:Array<Float> = [];
	final speeds:Array<Float> = [];
	var bunnyCount = 0;
	var count = 1000;
	var incrementCount = 0;
	var frame = -1;
	var firstFrameMs = 0.;
	var last = 0.;
	final deltas:Array<Float> = [];
	var windowStart = 0.;
	var maxCount = 0;
	var done = false;
	var quitAfterFrame = -1;

	/** Creates the scene, cleared to raylib's RAYWHITE. */
	public function new() {
		super();
		background = 0xfff5f5f5;
	}

	// xorshift32, the same in every contender, so every bunny starts the same.
	static function rnd(min:Int, max:Int):Int {
		var x = seed;
		x ^= x << 13;
		x ^= x >>> 17;
		x ^= x << 5;
		seed = x;
		return min + (x >>> 8) % (max - min + 1);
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
		image = resources.loadImageData("wabbit_alpha.png");
	}

	override public function enter():Void {
		var config = application.config;
		incrementCount = config.getInt("incrementCount", 0);
		count = incrementCount > 0 ? config.getInt("startCount", incrementCount) : config.getInt("count", 1000);
		quitAfterFrame = config.getInt("quit_after_frame", -1);
		addSceneLayer(world);
		batch = world.root.add(new SpriteBatch2d(image));
		batch.anchorX = 0;
		batch.anchorY = 0;
	}

	function spawn(n:Int):Void {
		var first = bunnyCount;
		bunnyCount += n;
		batch.quadCount = bunnyCount;
		var tints = batch.tints;
		for (i in first...bunnyCount) {
			places.push(rnd(0, 800 - 32));
			places.push(rnd(40, 450 - 32));
			speeds.push(rnd(-250, 250) / 60.0);
			speeds.push(rnd(-250, 250) / 60.0);
			var r = rnd(50, 240);
			var g = rnd(80, 240);
			var b = rnd(100, 240);
			tints[i] = 0xff000000 | (r << 16) | (g << 8) | b;
		}
	}

	override public function update(delta:Float):Void {
		if (done)
			return;
		var target = #if js "page" #else "native-gl" #end;
		var now = wallMs();
		if (frame < 0)
			spawn(count);
		else
			deltas.push(now - last);
		last = now;
		frame++;
		var w = 32, h = 32, sw = 800, sh = 450;
		var positions = batch.positions;
		for (i in 0...bunnyCount) {
			var x = places[i * 2] += speeds[i * 2];
			var y = places[i * 2 + 1] += speeds[i * 2 + 1];
			if (((x + w / 2) > sw) || ((x + w / 2) < 0))
				speeds[i * 2] *= -1;
			if (((y + h / 2) > sh) || ((y + h / 2 - 40) < 0))
				speeds[i * 2 + 1] *= -1;
			// Whole pixels, as raylib draws them.
			positions[i * 2] = Std.int(x);
			positions[i * 2 + 1] = Std.int(y);
		}
		if (quitAfterFrame >= 0 && frame >= quitAfterFrame) {
			done = true;
			application.quit();
			return;
		}
		if (frame == 0)
			firstFrameMs = wallMs();
		if (incrementCount <= 0) {
			if (deltas.length == 120 + 600) {
				var timed = deltas.slice(120);
				var sorted = timed.copy();
				sorted.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
				var sum = 0.0;
				for (d in timed)
					sum += d;
				var mean = sum / timed.length;
				emit('{"contender":"gyre-2d-batch","target":"$target","mode":"count","count":$count,"mean_ms":$mean,"median_ms":${sorted[300]},"p95_ms":${sorted[570]},"fps":${1000 / mean},"first_frame_ms":$firstFrameMs}');
				done = true;
				application.quit();
			}
		} else if (deltas.length >= 120 && (deltas.length - 120) % 60 == 0) {
			// The last 60 frames, after a 120-frame warm-up.
			if (deltas.length > 120) {
				var fps = 60 * 1000 / (now - windowStart);
				if (fps >= 59 && bunnyCount < 2000000) {
					maxCount = bunnyCount;
					spawn(incrementCount);
				} else {
					emit('{"contender":"gyre-2d-batch","target":"$target","mode":"ramp","max_count":$maxCount,"last_fps":$fps,"first_frame_ms":$firstFrameMs}');
					done = true;
					application.quit();
				}
			}
			windowStart = now;
		}
	}
}
