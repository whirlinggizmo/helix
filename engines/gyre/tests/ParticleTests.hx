import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Model3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Scene;
import helix.gyre.renderer.BlendedPass;
import helix.gyre.renderer.EmitterDraws;
import helix.gyre.renderer.Emitters;
import helix.gyre.renderer.SceneWalk;
import helix.platform.Blend;
import helix.services.assets.FileSystemSource;

/** Checks Gyre's particles (RENDERER.md step 9) over the platform's fakes and a stand-in GPU that records its draws: the particles
	installed by the first `ParticleEmitter3d` and not before; the emitter's defaults and clamps; the rate's births spread over a frame
	and along the way a moving emitter moved, in the cone around its up direction, at speeds between its minimum and maximum; a burst's
	place and color; the capacity's ring; the records written at a birth and uploaded only when one was born; one instanced draw an
	emitter, from its oldest particle, through the pipeline of its blend; an emitter blended by alpha sorted with the blended surfaces,
	an opaque one drawn first and writing the depth; what varies drawn at random after the rest, a picture of the range among it; the drag and
	the stretch as the vertex stage computes them; the pictures' sheet, and a texture that failed; the lit particles' program, by the default
	sun and by the light table; the time moved on at once; culling by the particles' box; pause, resume, stop, the scene's pause and
	`Always`; an emitter that isn't visible advancing without being drawn; the bounds under gravity; the clock's rebase; the records'
	texture disposed with the emitter, and retained under its handle and written again after a lost context. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class ParticleTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75.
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

	// An application at a design of 100 by 75, its scene entered, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Particles", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	// An emitter in the scene's layer's root at a place.
	static function emitter(scene:LayeredScene, capacity:Int, x:Float, y:Float, z:Float):ParticleEmitter3d {
		var e = scene.world.root.add(new ParticleEmitter3d(capacity));
		e.transform.position.set(x, y, z);
		return e;
	}

	// The next frame recorded: its log, and its draws of particles (two buffers of one float each).
	static var log:Array<String>;
	static var particleDraws:Array<Dynamic>;
	static var sceneDraws:Array<Dynamic>;

	static function drawn():Void {
		graphics.forget();
		frame();
		log = graphics.log.copy();
		sceneDraws = [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d];
		particleDraws = [for (d in sceneDraws) if (isParticles(d)) d];
	}

	static function isParticles(draw:Dynamic):Bool
		return draw.pipeline.buffers.length == 2 && draw.pipeline.buffers[1].stride == 4 && draw.pipeline.buffers[0].stride == 4;

	// A draw's pipeline's blend, as its integer.
	static function blendOf(draw:Dynamic):Int
		return draw.pipeline.blend;

	// A float of a particle's record, by its slot and the float's index (0 to 11), as the emitter's data texture was last uploaded.
	static function record(e:ParticleEmitter3d, slot:Int, float:Int):Float {
		var bytes:Bytes = graphics.textureData.get(e.records);
		return bytes.getFloat(slot * 48 + float * 4);
	}

	static function installation():Void {
		var scene = started();
		frame();
		check(SceneWalk.collectEmitter == null && Application.advanceEmitters == null && BlendedPass.addEmitters == null,
			"the particles aren't installed before an emitter is created");
		var e = emitter(scene, 20, 0, 0, -5);
		check(SceneWalk.collectEmitter != null && Application.advanceEmitters != null && BlendedPass.drawEmitters != null,
			"the first emitter installs the particles");
		check(e.capacity == 20 && e.state == Playing && e.particlesPerSecond == 20 && e.minLifetime == 1 && e.maxLifetime == 1 && e.endScale == 1
			&& e.minSpeed == 1 && e.maxSpeed == 2,
			"an emitter's defaults: playing, 20 a second, a second each, 1 to 2 units a second");
		check(near(e.spread, Math.PI / 4) && near(e.size, .1) && e.color == 0xffffffff && e.endColor == 0x00ffffff && e.blend == Add && e.gravity == 0,
			"the rest of the defaults: a quarter of pi, 0.1 units, white fading to clear, added");
		e.particlesPerSecond = -1;
		e.minLifetime = e.maxLifetime = -2;
		e.spread = 4;
		e.size = -1;
		check(e.particlesPerSecond == 0 && e.minLifetime == 0 && e.maxLifetime == 0 && near(e.spread, Math.PI) && e.size == 0,
			"particles a second, lifetime and size clamp to 0, spread to pi");
		e.spread = -1;
		check(e.spread == 0, "spread clamps to 0");
		check(new ParticleEmitter3d(0).capacity == 1, "the capacity clamps to 1");
		e.dispose();
	}

	static function rate():Void {
		var scene = started();
		var e = emitter(scene, 100, 0, 0, -5);
		for (_ in 0...60)
			frame();
		check(e.particleCount >= 19 && e.particleCount <= 21, 'a second at 20 a second leaves about 20 alive (${e.particleCount})');
		drawn();
		check(particleDraws.length == 1, 'one draw for the emitter (${particleDraws.length})');
		var d = particleDraws[0];
		check(d.instanceCount == e.span && d.firstInstance == 0 && d.count == 6, "the draw's instances are the particles from the oldest");
		check(blendOf(d) == (helix.gyre.renderer.SurfaceBlend.ADDED : Int)
			&& !d.pipeline.depthWrite
			&& d.pipeline.cull == helix.platform.CullFace.None,
			"added by default, depth tested and not written, both faces");
		check(d.textures[0] == e.records && graphics.textures.get(e.records).width == 300 && graphics.textures.get(e.records).height == 1,
			"the records are a data texture of three texels a particle");
		// Each particle alive: a lifetime of 1, white, upward within the cone at 1 to 2 units a second.
		var oldest = (e.head - e.span + e.capacity) % e.capacity;
		for (k in 0...e.span) {
			var slot = (oldest + k) % e.capacity;
			var vx = record(e, slot, 4),
				vy = record(e, slot, 5),
				vz = record(e, slot, 6);
			var speed = Math.sqrt(vx * vx + vy * vy + vz * vz);
			check(near(record(e, slot, 7), 1) && record(e, slot, 8) == 0xffffff && record(e, slot, 9) == 255, "a particle's lifetime and color");
			check(speed >= 1 - 1e-4 && speed <= 2 + 1e-4, 'a particle starts at 1 to 2 units a second ($speed)');
			check(Math.acos(vy / speed) <= Math.PI / 4 + 1e-4, "a particle starts within the cone around the emitter's up");
			check(near(record(e, slot, 0), 0) && near(record(e, slot, 2), -5), "a particle starts at the emitter");
		}
		// The births of a frame spread over its time: at 600 a second, ten a frame a sixtieth of a second apart.
		e.particlesPerSecond = 600;
		drawn();
		check([for (line in log) if (line.indexOf('update ${e.records} ') == 0) line].length == 1, "the records are uploaded once in a frame with births");
		var times = [
			for (k in 0...10)
				e.slots[((e.head - 10 + k + e.capacity) % e.capacity) * Emitters.SLOT + Emitters.BORN]
		];
		var even = true;
		for (k in 1...10)
			if (!near(times[k] - times[k - 1], 1 / 600, 1e-9))
				even = false;
		check(even && near(times[9], e.clock, 1e-9), 'a frame\'s births are spread evenly over its time ($times)');
		// A moving emitter's births are spread along the way it moved.
		e.transform.position.x = 1;
		frame();
		var xs = [
			for (k in 0...10)
				e.slots[((e.head - 10 + k + e.capacity) % e.capacity) * Emitters.SLOT + Emitters.X]
		];
		check(near(xs[0], .1) && near(xs[4], .5) && near(xs[9], 1), 'a moving emitter\'s births are spread along its way ($xs)');
		// The records aren't uploaded in a frame without a birth.
		e.particlesPerSecond = 0;
		frame();
		drawn();
		check([for (line in log) if (line.indexOf('update ${e.records} ') == 0) line].length == 0, "the records aren't uploaded without a birth");
		check(particleDraws.length == 1, "the particles alive are still drawn");
	}

	static function bursts():Void {
		var scene = started();
		var e = emitter(scene, 10, 0, 0, -5);
		e.particlesPerSecond = 0;
		frame();
		check(e.particleCount == 0, "an emitter at 0 particles a second doesn't emit");
		e.burst(4, 1, 2, -6, 0xffff8000);
		check(e.particleCount == 4, "a burst's particles are alive at once");
		drawn();
		check(near(record(e, 0, 0), 1) && near(record(e, 0, 1), 2) && near(record(e, 0, 2), -6), "a burst's particles start at its point");
		check(record(e, 0, 8) == 0xff8000 && record(e, 0, 9) == 255 && record(e, 0, 10) == 1 && record(e, 0, 11) == 0,
			"a burst's color is used in place of the emitter's");
		e.burst(15, 0, 0, -5);
		check(e.particleCount == 10 && e.span == 10, "past the capacity, the oldest particles are replaced");
		var turned = emitter(scene, 50, 0, 0, -5);
		turned.particlesPerSecond = 0;
		turned.spread = 0;
		helix.math.Quaternion.fromAxisAngle(0, 0, 1, -Math.PI / 2, turned.transform.rotation);
		turned.burst(1, 0, 0, -5);
		var vx = turned.slots[Emitters.VX], vy = turned.slots[Emitters.VY];
		check(vx > .99 && Math.abs(vy) < 1e-6, 'a burst starts along the emitter\'s up as its transform sets it ($vx, $vy)');
	}

	static function blends():Void {
		var scene = started();
		var glow = emitter(scene, 10, 0, 0, -6),
			smoke = emitter(scene, 10, 0, 0, -8),
			sparks = emitter(scene, 10, 0, 0, -4);
		for (e in [glow, smoke, sparks]) {
			e.particlesPerSecond = 0;
			e.minSpeed = e.maxSpeed = 0;
		}
		smoke.blend = Alpha;
		sparks.blend = Opaque;
		var glass = app.resources.createMaterial3d();
		glass.resource.blend = Alpha;
		var pane = scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, .1)), glass));
		pane.transform.position.set(0, 0, -7);
		glow.burst(2, 0, 0, -6);
		smoke.burst(2, 0, 0, -8);
		sparks.burst(2, 0, 0, -4);
		drawn();
		check(particleDraws.length == 3, "three emitters are three draws");
		var order = [for (d in sceneDraws) isParticles(d) ? d.textures[0] : -1];
		check(order.join(",") == '${sparks.records},${smoke.records},-1,${glow.records}',
			'the opaque emitter first, then by alpha back to front with the pane, then the added one ($order)');
		var opaque = particleDraws[0];
		check(opaque.pipeline.depthWrite && blendOf(opaque) == (Blend.OPAQUE : Int), "opaque particles cover what's behind and write the depth");
		check(blendOf(particleDraws[1]) == (Blend.ALPHA : Int)
			&& !particleDraws[1].pipeline.depthWrite, "particles by alpha are blended by their alpha");
	}

	static function culling():Void {
		var scene = started();
		var e = emitter(scene, 10, 0, 0, 5);
		e.particlesPerSecond = 0;
		e.burst(3, 0, 0, 5);
		drawn();
		check(particleDraws.length == 0, "particles behind the camera aren't drawn");
		e.burst(1, 0, 0, -5);
		drawn();
		check(particleDraws.length == 1 && particleDraws[0].instanceCount == 4, "an emitter with a particle in view draws all of its particles");
		var empty = emitter(scene, 10, 0, 0, -5);
		empty.particlesPerSecond = 0;
		drawn();
		check(particleDraws.length == 1, "an emitter without particles isn't drawn");
	}

	static function states():Void {
		var scene = started();
		var e = emitter(scene, 100, 0, 0, -5);
		for (_ in 0...10)
			frame();
		var clock = e.clock, count = e.particleCount;
		e.pause();
		check(e.state == Paused, "pause pauses");
		for (_ in 0...10)
			frame();
		check(e.clock == clock && e.particleCount == count, "a paused emitter's particles stay where they are");
		drawn();
		check(particleDraws.length == 1, "a paused emitter's particles are drawn");
		e.burst(2, 0, 0, -5);
		check(e.particleCount == count + 2, "a burst is emitted while paused");
		e.resume();
		frame();
		check(e.state == Playing && e.clock > clock, "resume continues");
		scene.paused = true;
		frame();
		clock = e.clock;
		for (_ in 0...5)
			frame();
		check(e.clock == clock && e.state == Playing, "the scene's pause stops a pausable emitter, its state unchanged");
		e.processMode = Always;
		frame();
		check(e.clock > clock, "an emitter running Always advances while the scene is paused");
		scene.paused = false;
		e.processMode = Inherit;
		e.stop();
		check(e.state == Stopped && e.particleCount == 0, "stop removes the particles alive");
		for (_ in 0...5)
			frame();
		check(e.particleCount == 0, "a stopped emitter doesn't emit");
		drawn();
		check(particleDraws.length == 0, "a stopped emitter without particles isn't drawn");
		e.burst(3, 0, 0, -5);
		clock = e.clock;
		frame();
		check(e.particleCount == 3 && e.clock > clock, "a burst after stop is emitted and moves");
		e.play();
		check(e.state == Playing, "play starts the rate again");
		// An emitter that isn't visible advances without being drawn.
		e.visible = false;
		clock = e.clock;
		drawn();
		check(e.clock > clock && particleDraws.length == 0, "an emitter that isn't visible advances and isn't drawn");
		e.visible = true;
		drawn();
		check(particleDraws.length == 1, "it is drawn once visible again");
	}

	static function boundsAndRebase():Void {
		var scene = started();
		var e = emitter(scene, 10, 0, 0, -5);
		e.particlesPerSecond = 0;
		e.minSpeed = e.maxSpeed = 0;
		e.gravity = -10;
		e.minLifetime = e.maxLifetime = 5;
		check(e.computeBounds() == null, "an emitter without particles doesn't have bounds");
		e.burst(1, 0, 0, -5);
		for (_ in 0...30)
			frame();
		var age = e.clock - e.slots[Emitters.BORN];
		var box = e.computeBounds(new Aabb3d());
		check(box != null && near(box.centerY, -5 * age * age, 1e-6) && near(box.maxX - box.minX, e.size * 2 * Emitters.CORNER, 1e-9),
			'the bounds are around where the particle is now, under gravity (${box.centerY})');
		// The clock rebased after 1,024 seconds: each record's birth counted from the new epoch.
		var born = e.slots[Emitters.BORN];
		Emitters.advance(e, 1030, e.computeWorld());
		check(e.epoch == Math.ffloor(e.clock) && e.epoch > 1000, "the clock is rebased past 1,024 seconds");
		check(near(e.recordBytes.getFloat(12), born - e.epoch, 1e-3)
			&& e.recordsChanged, "the records' birth times are counted from the new epoch");
	}

	static function lifetimesAndScale():Void {
		var scene = started();
		var e = emitter(scene, 200, 0, 0, -5);
		e.particlesPerSecond = 0;
		e.minSpeed = e.maxSpeed = 0;
		e.minLifetime = 2;
		e.maxLifetime = 4;
		e.burst(200, 0, 0, -5);
		var least = 9., most = 0.;
		for (slot in 0...200) {
			var life = e.recordBytes.getFloat(slot * 48 + 28);
			least = Math.min(least, life);
			most = Math.max(most, life);
		}
		check(least >= 2 && least < 2.2 && most <= 4 && most > 3.8, 'each lasts a time between the least and the most ($least to $most)');
		Emitters.advance(e, 3, e.computeWorld());
		check(e.particleCount > 60 && e.particleCount < 140, 'so they die one by one (${e.particleCount} left)');
		e.maxLifetime = 1;
		e.stop();
		e.burst(1, 0, 0, -5);
		check(e.recordBytes.getFloat(28) == 2, "a most under the least is the least");
		var narrow = e.computeBounds(new Aabb3d());
		var width = narrow.maxX - narrow.minX;
		e.endScale = 3;
		e.burst(1, 0, 0, -5);
		var wide = e.computeBounds(new Aabb3d());
		check(near(wide.maxX - wide.minX, width * 3, 1e-6), "the bounds are the largest a particle grows to");
		drawn();
		var draws = app.renderer.useEmitters();
		check(particleDraws.length == 1 && value(draws.plain.change, 0) == 3, "the scale is written for the draw");
		e.endScale = -1;
		check(e.endScale == 0, "the scale clamps to 0");
	}

	// A component of a uniform as the last draw wrote it.
	static function value(place:helix.gyre.renderer.Program.UniformPlace, component:Int):Float
		return place.bytes.getFloat(place.offset + component * 4);

	static function variation():Void {
		var scene = started();
		var e = emitter(scene, 100, 0, 0, -5);
		e.particlesPerSecond = 0;
		e.minSpeed = e.maxSpeed = 0;
		check(e.sizeVariation == 0 && e.angleVariation == 0 && e.drag == 0 && e.fadeIn == 0 && e.stretchSeconds == 0 && !e.lit && e.columnCount == 1
			&& e.rowCount == 1 && e.firstFrame == 0 && e.frameCount == null && e.frameOrder == OverLifetime && e.imageHandle == ResourceHandle.none,
			"the defaults don't vary, slow, fade in, stretch, light or picture a particle");
		e.sizeVariation = e.fadeIn = 2;
		e.angleVariation = 4;
		e.drag = e.stretchSeconds = -1;
		e.columnCount = e.rowCount = e.firstFrame = -3;
		e.frameCount = 0;
		check(e.sizeVariation == 1 && e.fadeIn == 1 && near(e.angleVariation, Math.PI) && e.drag == 0 && e.stretchSeconds == 0 && e.columnCount == 1
			&& e.rowCount == 1 && e.firstFrame == 0 && e.frameCount == 1,
			"each is clamped");
		// The same numbers are drawn with and without what varies after them.
		var plain = emitter(scene, 1, 0, 0, -5),
			varied = emitter(scene, 1, 0, 0, -5);
		varied.random.seed = 7;
		plain.random.seed = 7;
		varied.sizeVariation = .5;
		for (one in [plain, varied]) {
			one.particlesPerSecond = 0;
			one.burst(1, 0, 0, -5);
		}
		check([for (i in 0...8) plain.recordBytes.getFloat(i * 4)].join(",") == [for (i in 0...8) varied.recordBytes.getFloat(i * 4)].join(","),
			"a particle whose size varies starts as one that doesn't");
		e.sizeVariation = .5;
		e.angleVariation = 1;
		e.columnCount = e.rowCount = 4;
		e.firstFrame = 8;
		e.frameCount = 4;
		e.frameOrder = Random;
		e.burst(100, 0, 0, -5, 0x40123456);
		var least = 9., most = 0., left = 9., right = -9., frames = new Map<Int, Bool>();
		for (slot in 0...100) {
			var scale = e.recordBytes.getFloat(slot * 48 + 40),
				angle = e.recordBytes.getFloat(slot * 48 + 44),
				code = Std.int(e.recordBytes.getFloat(slot * 48 + 36));
			least = Math.min(least, scale);
			most = Math.max(most, scale);
			left = Math.min(left, angle);
			right = Math.max(right, angle);
			frames.set(code >> 8, true);
			check(code & 255 == 0x40 && e.recordBytes.getFloat(slot * 48 + 32) == 0x123456, "the color is beside the picture");
		}
		check(least >= .5 && least < .55 && most <= 1.5 && most > 1.45, 'sizes are from a half to one and a half ($least to $most)');
		check(left >= -1 && left < -.9 && right <= 1 && right > .9, 'angles are within one radian to either side ($left to $right)');
		var found = [for (f in frames.keys()) f];
		found.sort((a, b) -> a - b);
		check(found.join(",") == "8,9,10,11", 'each has a picture of the range ($found)');
		var box = e.computeBounds(new Aabb3d());
		check(near(box.maxX - box.minX, e.size * e.largest * 2 * Emitters.CORNER, 1e-9) && near(e.largest, most, 1e-6),
			"the bounds are around the largest particle");
		e.stop();
		e.sizeVariation = 0;
		e.burst(1, 0, 0, -5);
		box = e.computeBounds(box);
		check(near(box.maxX - box.minX, e.size * 2 * Emitters.CORNER, 1e-9), "and shrink once it is removed");
	}

	static function motion():Void {
		var scene = started();
		var e = emitter(scene, 1, 0, 0, -5);
		e.particlesPerSecond = e.spread = 0;
		e.minSpeed = e.maxSpeed = 4;
		e.minLifetime = e.maxLifetime = 10;
		e.gravity = -9.8;
		e.drag = 2;
		e.burst(1, 0, 4, -5);
		e.advance(1.5);
		// The same motion in small steps: the speed changed by gravity and the air.
		var y = 4., v = 4., step = 1.5 / 100000;
		for (_ in 0...100000) {
			var a = -9.8 - 2 * v;
			y += v * step + .5 * a * step * step;
			v += a * step;
		}
		var box = e.computeBounds(new Aabb3d());
		check(near(box.centerY, y, 1e-3), 'the air slows a particle as it falls (${box.centerY}, $y)');
		var tall = box.maxY - box.minY;
		e.stretchSeconds = .1;
		Emitters.settle(e);
		box = e.computeBounds(box);
		check(near(box.maxY - box.minY - tall, Math.abs(v) * .1, 1e-3), "a stretched particle reaches by its speed");
		drawn();
		var own = app.renderer.useEmitters().plain;
		check(value(own.change, 1) == 2 && near(value(own.change, 2), .1), "the drag and the stretch are written for the draw");
	}

	static function pictures():Void {
		var scene = started();
		var e = emitter(scene, 4, 0, 0, -5);
		e.particlesPerSecond = 0;
		var sheet = app.resources.createImageData(helix.services.images.ImageData.filled(64, 32, 0xffffffff));
		e.imageHandle = sheet;
		e.columnCount = 4;
		e.rowCount = 4;
		e.firstFrame = 4;
		e.burst(1, 0, 0, -5);
		drawn();
		var draws = app.renderer.useEmitters(), own = draws.plain;
		check(particleDraws.length == 1
			&& particleDraws[0].textures[own.textureSlot] != 0
			&& particleDraws[0].textures[own.recordSlot] == e.records
			&& value(own.kind, 0) == 1,
			"the emitter's texture is drawn");
		check([for (i in 0...4) value(own.sheet, i)].join(",") == "4,4,4,12", "null is the rest of the pictures");
		check(value(own.pictured, 0) == .5 * 4 / 64 && value(own.pictured, 1) == .5 * 4 / 32 && value(own.pictured, 2) == .5,
			"a picture is read half a texel inside its edges, at its proportions");
		e.frameCount = 100;
		e.firstFrame = 14;
		drawn();
		check([for (i in 0...4) value(own.sheet, i)].join(",") == "4,4,14,2", "a range past the last picture is clamped");
		e.firstFrame = 99;
		drawn();
		check([for (i in 0...4) value(own.sheet, i)].join(",") == "4,4,15,1", "and a first one past it is the last");
		e.frameOrder = Random;
		drawn();
		check(value(own.sheet, 3) == 0, "at random, each record's own is drawn");
		e.imageHandle = app.resources.loadImageData("missing.png");
		drawn();
		check(e.imageHandle.failed && particleDraws.length == 1 && value(own.kind, 0) == 2, "a failed texture's particles are drawn magenta");
		e.imageHandle = ResourceHandle.none;
		drawn();
		check(value(own.kind, 0) == 0 && particleDraws[0].textures[own.textureSlot] == 0, "without a texture, dots are drawn");
		e.imageHandle = sheet;
		var entry = helix.gyre.ResourceTable.entryOf(sheet.toInt());
		var uses = entry.uses;
		e.dispose();
		check(entry.uses == uses - 1 && e.imageHandle == ResourceHandle.none, "a disposed emitter ends its image's use");
	}

	static function light():Void {
		var scene = started();
		check(EmitterDraws.lightProgram == null, "the lit particles aren't installed before an emitter is lit");
		var e = emitter(scene, 4, 0, 0, -5);
		e.particlesPerSecond = 0;
		e.lit = true;
		e.burst(1, 0, 0, -5);
		drawn();
		var draws = app.renderer.useEmitters(), p = draws.lit.program;
		check(particleDraws.length == 1 && draws.plain == null, "a lit emitter is drawn through a program of its own");
		check(value(p.placeOf("sunColor"), 0) == 1 && p.textures[p.lightSlot] == 0, "without a light, it is lit by the default sun");
		var lamp = new helix.gyre.PointLight3d();
		scene.world.root.add(lamp);
		lamp.transform.position.set(0, 1, -5);
		drawn();
		check(value(p.placeOf("sunColor"), 0) == 0 && p.textures[p.lightSlot] != 0 && value(p.placeOf("lightSlices"), 2) >= 1,
			"with one, it reads the layer's light table without a model in the layer");
		check(value(p.placeOf("lightLayers"), 2) == 1, "it is in the first light layer");
	}

	static function advancing():Void {
		var scene = started();
		var e = emitter(scene, 100, 1, 2, -5);
		e.minLifetime = e.maxLifetime = 2;
		e.advance(3);
		check(e.particleCount >= 39 && e.particleCount <= 41, 'advanced, the particles of the last two seconds are alive (${e.particleCount})');
		var x = 0.;
		for (k in 0...e.span)
			x = Math.max(x, Math.abs(e.slots[k * Emitters.SLOT + Emitters.X] - 1));
		check(x == 0, "each started where the emitter is");
		var clock = e.clock;
		e.advance(-1);
		e.pause();
		e.advance(1);
		check(e.clock == clock, "a time under 0, or paused, doesn't move it");
	}

	static function lifetimeOfRecords():Void {
		var scene = started();
		var e = emitter(scene, 10, 0, 0, -5);
		e.particlesPerSecond = 0;
		e.burst(2, 0, 0, -5);
		drawn();
		var texture = e.records;
		check(texture != 0 && graphics.textures.exists(texture), "the records' texture is created at the first draw");
		// The platform recreates a data texture under its handle, its texels cleared.
		graphics.loseContext();
		app.renderer.restored();
		check(e.records == texture && e.recordsChanged, "a lost context retains the records' texture, to be written again");
		drawn();
		check(e.records == texture && graphics.textures.exists(texture) && particleDraws.length == 1, "the records' texture is drawn under its handle");
		check([for (line in log) if (line.indexOf('update ${e.records} ') == 0) line].length == 1 && near(record(e, 0, 2), -5),
			"the records are written again from the emitter's bytes");
		texture = e.records;
		e.dispose();
		check(!graphics.textures.exists(texture), "the records' texture is disposed with the emitter");
		frame();
		check(Emitters.emitters.indexOf(e) < 0, "a disposed emitter is forgotten");
	}

	static function main():Void {
		installation();
		rate();
		bursts();
		blends();
		culling();
		states();
		boundsAndRebase();
		lifetimesAndScale();
		variation();
		motion();
		pictures();
		light();
		advancing();
		lifetimeOfRecords();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
