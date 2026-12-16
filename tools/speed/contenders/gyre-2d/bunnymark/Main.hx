import helix.gyre.Application;
import helix.gyre.ResourceHandle;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.SceneLayer2d;
import helix.gyre.Sprite2d;
import helix.services.images.ImageData;

/** A bunny, as raylib's bunnymark has it: its position and speed, and the sprite that draws it. */
class Bunny {
	/** The position, in design pixels. */
	public var x:Float;

	public var y:Float;

	/** The speed, in design pixels a frame. */
	public var speedX:Float;

	public var speedY:Float;

	/** The node drawing it. */
	public final node:Sprite2d;

	/** Creates a bunny. */
	public function new(x:Float, y:Float, speedX:Float, speedY:Float, node:Sprite2d) {
		this.x = x;
		this.y = y;
		this.speedX = speedX;
		this.speedY = speedY;
		this.node = node;
	}
}

/**
	raylib's textures_bunnymark on Gyre, for tools/gen_speed.py: each bunny a `Sprite2d` in a 2D layer whose camera isn't moved, so a unit
	is a design pixel from the window's top left, its anchor at the top left as raylib draws a texture, moved in `update`, in a design of
	800 by 450. It spawns from run options instead of the mouse: count=N spawns N bunnies, draws 120 frames to warm up and times 600, then
	prints one JSON line. incrementCount=N starts at startCount=M bunnies (N without it) and adds N each 60 frames while those averaged 59
	fps, printing the largest count that did. quit_after_frame=N quits after the Nth frame's update, the bunnies drawn where that frame left
	them, for comparing a picture. Every bunny starts the same from a fixed xorshift32 seed, as in the C version.
**/
class Main {
	static function main():Void {
		// Natively unpaced, as every contender is timed: presenting doesn't wait for the display.
		new Application({
			title: "gyre-2d bunnymark",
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
	// The layer the bunnies are drawn in.
	final world = new SceneLayer2d();
	final bunnies:Array<Bunny> = [];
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
	}

	function spawn(n:Int):Void {
		for (_ in 0...n) {
			var px = rnd(0, 800 - 32);
			var py = rnd(40, 450 - 32);
			var sx = rnd(-250, 250) / 60.0;
			var sy = rnd(-250, 250) / 60.0;
			var r = rnd(50, 240);
			var g = rnd(80, 240);
			var b = rnd(100, 240);
			var node = world.root.add(new Sprite2d(image));
			node.anchorX = node.anchorY = 0;
			node.tint = 0xff000000 | (r << 16) | (g << 8) | b;
			bunnies.push(new Bunny(px, py, sx, sy, node));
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
		for (b in bunnies) {
			b.x += b.speedX;
			b.y += b.speedY;
			if (((b.x + w / 2) > sw) || ((b.x + w / 2) < 0))
				b.speedX *= -1;
			if (((b.y + h / 2) > sh) || ((b.y + h / 2 - 40) < 0))
				b.speedY *= -1;
			// Whole pixels, as raylib draws them.
			var node = b.node;
			node.transform.position.set(Std.int(b.x), Std.int(b.y));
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
				emit('{"contender":"gyre-2d","target":"$target","mode":"count","count":$count,"mean_ms":$mean,"median_ms":${sorted[300]},"p95_ms":${sorted[570]},"fps":${1000 / mean},"first_frame_ms":$firstFrameMs}');
				done = true;
				application.quit();
			}
		} else if (deltas.length >= 120 && (deltas.length - 120) % 60 == 0) {
			// The last 60 frames, after a 120-frame warm-up.
			if (deltas.length > 120) {
				var fps = 60 * 1000 / (now - windowStart);
				if (fps >= 59 && bunnies.length < 2000000) {
					maxCount = bunnies.length;
					spawn(incrementCount);
				} else {
					emit('{"contender":"gyre-2d","target":"$target","mode":"ramp","max_count":$maxCount,"last_fps":$fps,"first_frame_ms":$firstFrameMs}');
					done = true;
					application.quit();
				}
			}
			windowStart = now;
		}
	}
}
