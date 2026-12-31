package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.ParticleEmitter3d;
import helix.math.Matrix4;
import helix.math.Vector3;

/** The particles' simulation on the CPU: each emitter's births (where, when, how fast and how long each lives) and the particles alive
	counted, their box in the world computed. A particle is written once, at its birth, into its slot of the emitter's ring and into
	the records its draw reads (`EmitterDraws`), and the vertex stage computes where it is from its age, so a frame doesn't move a
	particle on the CPU.

	Each frame, after the scene's update, every emitter in the current scene's layers is advanced by the game's seconds (the real seconds
	for an emitter whose process mode resolves to `Always`, 0 while it is paused), at its drawn place. The births its rate owes are
	spread evenly over the frame's time, along the way it moved, so a steady rate doesn't clump and a moving emitter leaves a trail.
	Births draw from the emitter's own random numbers through `Trig` (`Random.nextInCone`), so a seed produces the same particles on
	every target. An emitter's clock is rebased every 1,024 seconds, so a record's 32-bit birth time stays precise.

	Installed by the first `ParticleEmitter3d`, so an application without particles doesn't link it. Cribbed from helix-raylib's
	`Emitters` (the births along the way, the ring, the dead released from its front). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ParticleEmitter3d)
class Emitters {
	// A particle's floats in its slot, and where each is.
	static inline final SLOT = 8;
	static inline final BORN = 0;
	static inline final LIFE = 1;
	static inline final X = 2;
	static inline final Y = 3;
	static inline final Z = 4;
	static inline final VX = 5;
	static inline final VY = 6;
	static inline final VZ = 7;

	// A particle's record: three texels of 16 bytes (where and when it was born; its velocity and its lifetime; its color at birth as a
	// whole number of 24 bits, its alpha of 8 bits plus 256 times its picture, its size's share and its angle), and the particles a row of the records' data texture contains.
	static inline final RECORD_BYTES = 48;
	static inline final ROW = 256;

	// The pictures a record's number can count, as a 32-bit float is exact to 24 bits.
	static inline final MOST_FRAMES = 65536;

	// The drag below which a particle is moved as without any, where its division would lose a 32-bit float's digits.
	static inline final LEAST_DRAG = 1e-3;

	// How far an emitter's clock advances from the time its records count from before they count from a later one, in seconds.
	static inline final REBASE = 1024.;

	// Half a square's diagonal over its side: how far a dot's corner reaches from its middle, in any facing, for a size of 1.
	static inline final CORNER = 0.7071067811865476;

	// Every emitter created and not disposed, advanced each frame while in the current scene's layers, and the count created, which
	// seeds each one's random numbers.
	static final emitters:Array<ParticleEmitter3d> = [];
	static var created = 0;

	// The direction a birth's cone is around, and the direction it draws; the emitter's drawn world matrix.
	static final cone = new Vector3();
	static final direction = new Vector3();
	static final world = new Matrix4();

	// Installs the emitters' advance after each scene's update, after the 2D emitters' when those are installed (Emitters2d), and their
	// draws.
	static function install():Void {
		if (SceneWalk.collectEmitter == null) {
			var others = Application.advanceEmitters;
			Application.advanceEmitters = others == null ? advanceAll : scene -> {
				others(scene);
				advanceAll(scene);
			};
			EmitterDraws.install();
		}
	}

	// The width of an emitter's records' data texture, in texels: three a particle, a row of ROW particles at most.
	static inline function recordWidth(capacity:Int):Int
		return (capacity < ROW ? capacity : ROW) * 3;

	// The rows of an emitter's records' data texture.
	static inline function recordRows(capacity:Int):Int
		return Std.int((capacity + ROW - 1) / ROW);

	// The records of an emitter of a capacity, every one a particle dead before it was born (a lifetime of 0).
	static function allocateRecords(capacity:Int):Bytes {
		var bytes = Bytes.alloc(recordWidth(capacity) * recordRows(capacity) * 16);
		bytes.fill(0, bytes.length, 0);
		return bytes;
	}

	// The emitters of the current scene's layers advanced, each by the frame's game seconds, or its real seconds for an emitter running
	// Always, at its drawn place. A disposed emitter is forgotten. The seconds are read from the application, not passed, as a Float
	// passed through a function value is boxed natively.
	static function advanceAll(scene:Scene):Void {
		var application = scene.owner;
		if (application == null)
			return;
		var delta = application.gameDelta,
			realDelta = application.frameTime.realDelta;
		var kept = 0;
		for (i in 0...emitters.length) {
			var e = emitters[i];
			if (e.disposed)
				continue;
			emitters[kept++] = e;
			if (!e.inScene(scene))
				continue;
			var seconds = e.state == Paused ? 0. : e.effectiveProcessMode() == Always ? realDelta : delta;
			advance(e, seconds, SceneWalk.drawnWorld(e, SceneWalk.fraction, world));
		}
		for (i in kept...emitters.length)
			emitters[i] = null;
		emitters.resize(kept);
	}

	// An emitter advanced by a time at its world matrix now: the births its rate owes while it plays, along the way from where it was,
	// each at the time it passed there; then the dead released and the alive counted. An emitter that didn't advance is placed where it
	// is, so it doesn't leave a trail across a move while it was paused.
	static function advance(e:ParticleEmitter3d, seconds:Float, world:Matrix4):Void {
		var x = world.m12, y = world.m13, z = world.m14;
		var ux = world.m4, uy = world.m5, uz = world.m6;
		var length = Math.sqrt(ux * ux + uy * uy + uz * uz);
		if (length > 0) {
			e.upX = ux / length;
			e.upY = uy / length;
			e.upZ = uz / length;
		} else {
			e.upX = e.upZ = 0;
			e.upY = 1;
		}
		if (!e.started || !(seconds > 0)) {
			e.started = true;
			e.lastX = x;
			e.lastY = y;
			e.lastZ = z;
		}
		if (seconds > 0) {
			var fromX = e.lastX,
				fromY = e.lastY,
				fromZ = e.lastZ,
				start = e.clock;
			if (e.state == Playing && e.particlesPerSecond > 0) {
				// More births than a billion an advance are a billion, as all but the newest are skipped anyway.
				var births = e.particlesPerSecond * seconds;
				e.owed += births < 1e9 ? births : 1e9;
				var owed = Math.ffloor(e.owed);
				e.owed -= owed;
				// Past the most alive, only the newest are born: the births before them are skipped.
				var n = owed > e.capacity ? e.capacity : Std.int(owed);
				var skipped = owed - n;
				for (i in 0...n) {
					var along = (skipped + i + 1) / owed;
					birth(e, start + seconds * along, fromX + (x - fromX) * along, fromY + (y - fromY) * along, fromZ + (z - fromZ) * along, e.color);
				}
			}
			e.clock = start + seconds;
			e.lastX = x;
			e.lastY = y;
			e.lastZ = z;
			if (e.clock - e.epoch > REBASE)
				rebase(e);
		}
		settle(e);
	}

	// Particles emitted at once at a point, at the emitter's time now, in the cone around its up direction as its transform sets it.
	static function burst(e:ParticleEmitter3d, count:Int, x:Float, y:Float, z:Float, color:Int):Void {
		if (count <= 0)
			return;
		e.computeWorldDirection(0, 1, 0, direction);
		e.upX = direction.x;
		e.upY = direction.y;
		e.upZ = direction.z;
		if (e.upX == 0 && e.upY == 0 && e.upZ == 0)
			e.upY = 1;
		var n = count > e.capacity ? e.capacity : count;
		for (_ in 0...n)
			birth(e, e.clock, x, y, z, color);
		e.unsettled = true;
	}

	// Every particle removed, the rate's owed births forgotten, and the next advance's place read as the emitter's start.
	static function clear(e:ParticleEmitter3d):Void {
		e.head = 0;
		e.span = 0;
		e.owed = 0;
		e.aliveCount = 0;
		e.unsettled = false;
		e.started = false;
		e.largest = 1;
		e.reach.makeEmpty();
	}

	// A particle born at a time and place, in the slot after the newest (the oldest's when every slot is used), its direction in the
	// cone around the emitter's up, its speed between the emitter's minimum and maximum, its lifetime between the emitter's too; written
	// into its slot and its record.
	static function birth(e:ParticleEmitter3d, when:Float, x:Float, y:Float, z:Float, color:Int):Void {
		e.random.nextInCone(cone.set(e.upX, e.upY, e.upZ), e.spread, direction);
		var low = e.minSpeed, high = e.maxSpeed > low ? e.maxSpeed : low;
		var speed = low + (high - low) * e.random.nextFloat();
		var vx = direction.x * speed,
			vy = direction.y * speed,
			vz = direction.z * speed;
		var life = e.minLifetime;
		if (e.maxLifetime > life)
			life += (e.maxLifetime - life) * e.random.nextFloat();
		// What varies is drawn after the rest, and only when it varies, so an emitter without variation emits the same particles.
		var scale = 1., angle = 0., frame = e.firstOfRange();
		if (e.sizeVariation > 0) {
			scale += e.sizeVariation * (2 * e.random.nextFloat() - 1);
			if (scale > e.largest)
				e.largest = scale;
		}
		if (e.angleVariation > 0)
			angle = e.angleVariation * (2 * e.random.nextFloat() - 1);
		if (e.frameOrder == Random)
			frame += Std.int(e.random.nextFloat() * e.countOfRange());
		if (frame >= MOST_FRAMES)
			frame = MOST_FRAMES - 1;
		var slot = e.head, s = e.slots, at = slot * SLOT;
		e.head = slot + 1 < e.capacity ? slot + 1 : 0;
		if (e.span < e.capacity)
			e.span++;
		s[at + BORN] = when;
		s[at + LIFE] = life;
		s[at + X] = x;
		s[at + Y] = y;
		s[at + Z] = z;
		s[at + VX] = vx;
		s[at + VY] = vy;
		s[at + VZ] = vz;
		var b = e.recordBytes, to = slot * RECORD_BYTES;
		b.setFloat(to, x);
		b.setFloat(to + 4, y);
		b.setFloat(to + 8, z);
		b.setFloat(to + 12, when - e.epoch);
		b.setFloat(to + 16, vx);
		b.setFloat(to + 20, vy);
		b.setFloat(to + 24, vz);
		b.setFloat(to + 28, life);
		b.setFloat(to + 32, color & 0xffffff);
		b.setFloat(to + 36, (color >>> 24) + 256 * frame);
		b.setFloat(to + 40, scale);
		b.setFloat(to + 44, angle);
		e.recordsChanged = true;
	}

	// The records' birth times counted from a later time, the clock's whole seconds.
	static function rebase(e:ParticleEmitter3d):Void {
		e.epoch = Math.ffloor(e.clock);
		var s = e.slots, b = e.recordBytes;
		for (slot in 0...e.capacity)
			b.setFloat(slot * RECORD_BYTES + 12, s[slot * SLOT + BORN] - e.epoch);
		e.recordsChanged = true;
	}

	// The oldest released while they're dead, then the particles alive counted and the box around where they are now, grown by a
	// particle's reach in any facing.
	static function settle(e:ParticleEmitter3d):Void {
		e.unsettled = false;
		var s = e.slots, n = e.capacity, clock = e.clock;
		while (e.span > 0) {
			var at = ((e.head - e.span + n) % n) * SLOT;
			if (clock - s[at + BORN] < s[at + LIFE])
				break;
			e.span--;
		}
		if (e.span == 0)
			e.largest = 1;
		var box = e.reach.makeEmpty();
		var gravity = e.gravity, drag = e.drag, stretch = e.stretchSeconds, alive = 0, fastest = 0.;
		var first = (e.head - e.span + n) % n;
		for (k in 0...e.span) {
			var slot = first + k;
			if (slot >= n)
				slot -= n;
			var at = slot * SLOT;
			var age = clock - s[at + BORN];
			if (age < 0 || age >= s[at + LIFE])
				continue;
			alive++;
			// How long the particle would have moved at its first speed to be where it is, and how far gravity moved it, as particles.glsl.
			var moved = age, fallen = .5 * age * age;
			if (drag > LEAST_DRAG) {
				moved = (1 - Math.exp(-drag * age)) / drag;
				fallen = (age - moved) / drag;
			}
			box.expand(s[at + X] + s[at + VX] * moved, s[at + Y] + s[at + VY] * moved + gravity * fallen, s[at + Z] + s[at + VZ] * moved);
			if (stretch > 0) {
				var left = drag > LEAST_DRAG ? 1 - drag * moved : 1.;
				var vx = s[at + VX] * left,
					vy = s[at + VY] * left + gravity * moved,
					vz = s[at + VZ] * left;
				fastest = Math.max(fastest, vx * vx + vy * vy + vz * vz);
			}
		}
		e.aliveCount = alive;
		if (alive > 0) {
			var r = e.size * e.largest * (e.endScale > 1 ? e.endScale : 1) * EmitterDraws.reachOf(e) + .5 * stretch * Math.sqrt(fastest);
			box.minX -= r;
			box.minY -= r;
			box.minZ -= r;
			box.maxX += r;
			box.maxY += r;
			box.maxZ += r;
		}
	}
}
