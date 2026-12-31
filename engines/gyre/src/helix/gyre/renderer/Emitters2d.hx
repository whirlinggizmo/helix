package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.ParticleEmitter2d;
import helix.math.Matrix3;
import helix.math.Trig;
import helix.platform.IGraphics;

/** `ParticleEmitter2d`'s particles: each emitter's births on the CPU (where, when, how fast and how long each lives), the particles alive
	counted and the box around their middles computed, and each frame every particle alive written into the quad batch at the emitter's
	place in the layer's order, its place computed from its age.

	Each frame, after the scene's update, every 2D emitter in the current scene's layers is advanced by the game's seconds (the real
	seconds for an emitter whose process mode resolves to `Always`, 0 while it is paused), at its drawn place. The births its rate owes
	are spread evenly over the frame's time, along the way it moved. A birth's direction is an angle within the spread on either side of
	the emitter's up direction, its local -y axis through its drawn world, drawn from the emitter's own random numbers through `Trig`, the
	angle before the speed, so a seed produces the same particles on every target.

	A particle's quad is a square in the layer, or the image's proportions, around its place, through the camera's view the walk computed
	(`Walk2d`) into design pixels, its color between its color at birth and the emitter's end color, in the quad batch's runs by alpha, added
	or opaque (`Walk2d.programOf`). An emitter whose particles' box doesn't reach into the window's visible area isn't written, and a
	particle outside the area is skipped. Without an image, the texture is a soft round dot, 64 texels wide, its alpha falling as
	`particle.frag`'s over the outer half of its radius, created at its first draw and again after a lost context.

	Installed by the first `ParticleEmitter2d`, beside the 3D emitters' advance when they are installed (`Emitters`), so an application
	without 2D particles doesn't link it. Cribbed from `Emitters` (the births along the way, the ring, the dead released from its front). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ParticleEmitter2d)
class Emitters2d {
	// A particle's floats in its slot, and where each is.
	static inline final SLOT = 6;
	static inline final BORN = 0;
	static inline final LIFE = 1;
	static inline final X = 2;
	static inline final Y = 3;
	static inline final VX = 4;
	static inline final VY = 5;

	// The dot's width and height, in texels.
	static inline final DOT = 64;

	// The 2D emitters created and not disposed, advanced each frame while in the current scene's layers, and the count created, which
	// seeds each one's random numbers.
	static final emitters:Array<ParticleEmitter2d> = [];
	static var created = 0;
	static var installed = false;

	// The emitter's world matrix, drawn at an advance and as set at a burst.
	static final world = new Matrix3();

	// The dot's texture and the graphics that created it, 0 and null until the first draw of a dot.
	static var dotTexture = 0;
	static var dotGraphics:Null<IGraphics> = null;

	// Installs the 2D emitters' advance after each scene's update, after the 3D emitters' when those are installed.
	static function install():Void {
		if (installed)
			return;
		installed = true;
		var others = Application.advanceEmitters;
		Application.advanceEmitters = others == null ? advanceAll : scene -> {
			others(scene);
			advanceAll(scene);
		};
	}

	// The 2D emitters of the current scene's layers advanced, each by the frame's game seconds, or its real seconds for an emitter running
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
			if (!inScene(e, scene))
				continue;
			var seconds = e.state == Paused ? 0. : e.effectiveProcessMode() == Always ? realDelta : delta;
			advance(e, seconds, Walk2d.drawnWorld(e, Walk2d.fraction, world));
		}
		for (i in kept...emitters.length)
			emitters[i] = null;
		emitters.resize(kept);
	}

	// Whether an emitter is in one of a scene's layers.
	static function inScene(e:ParticleEmitter2d, scene:Scene):Bool {
		var node:Node2d = e;
		while (node.parent != null)
			node = node.parent;
		var layer = node.rootOf;
		return layer != null && layer.scene == scene;
	}

	// The emitter's up direction read from a world matrix: its local -y axis, normalized; upward on the screen when the axis is 0.
	static function readUp(e:ParticleEmitter2d, world:Matrix3):Void {
		var ux = -world.c, uy = -world.d;
		var length = Math.sqrt(ux * ux + uy * uy);
		if (length > 0) {
			e.upX = ux / length;
			e.upY = uy / length;
		} else {
			e.upX = 0;
			e.upY = -1;
		}
	}

	// An emitter advanced by a time at its world matrix now: the births its rate owes while it plays, along the way from where it was,
	// each at the time it passed there; then the dead released and the alive counted. An emitter that didn't advance is placed where it
	// is, so it doesn't leave a trail across a move while it was paused.
	static function advance(e:ParticleEmitter2d, seconds:Float, world:Matrix3):Void {
		var x = world.tx, y = world.ty;
		readUp(e, world);
		if (!e.started || !(seconds > 0)) {
			e.started = true;
			e.lastX = x;
			e.lastY = y;
		}
		if (seconds > 0) {
			var fromX = e.lastX, fromY = e.lastY, start = e.clock;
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
					birth(e, start + seconds * along, fromX + (x - fromX) * along, fromY + (y - fromY) * along, e.color);
				}
			}
			e.clock = start + seconds;
			e.lastX = x;
			e.lastY = y;
		}
		settle(e);
	}

	// Particles emitted at once at a point in the layer, at the emitter's time now, around its up direction as its transform sets it.
	static function burst(e:ParticleEmitter2d, count:Int, x:Float, y:Float, color:Int):Void {
		if (count <= 0)
			return;
		readUp(e, e.computeWorld(world));
		var n = count > e.capacity ? e.capacity : count;
		for (_ in 0...n)
			birth(e, e.clock, x, y, color);
		e.unsettled = true;
	}

	// Every particle removed, the rate's owed births forgotten, and the next advance's place read as the emitter's start.
	static function clear(e:ParticleEmitter2d):Void {
		e.head = 0;
		e.span = 0;
		e.owed = 0;
		e.aliveCount = 0;
		e.unsettled = false;
		e.started = false;
		e.reach.makeEmpty();
	}

	// A particle born at a time and place, in the slot after the newest (the oldest's when every slot is used): its direction an angle
	// within the spread on either side of the emitter's up, its speed and its lifetime between the emitter's minimum and
	// maximum.
	static function birth(e:ParticleEmitter2d, when:Float, x:Float, y:Float, color:Int):Void {
		var angle = e.spread * (2 * e.random.nextFloat() - 1);
		var cos = Trig.cos(angle), sin = Trig.sin(angle);
		var dx = e.upX * cos - e.upY * sin, dy = e.upX * sin + e.upY * cos;
		var low = e.minSpeed, high = e.maxSpeed > low ? e.maxSpeed : low;
		var speed = low + (high - low) * e.random.nextFloat();
		var life = e.minLifetime;
		if (e.maxLifetime > life)
			life += (e.maxLifetime - life) * e.random.nextFloat();
		var slot = e.head, s = e.slots, at = slot * SLOT;
		e.head = slot + 1 < e.capacity ? slot + 1 : 0;
		if (e.span < e.capacity)
			e.span++;
		s[at + BORN] = when;
		s[at + LIFE] = life;
		s[at + X] = x;
		s[at + Y] = y;
		s[at + VX] = dx * speed;
		s[at + VY] = dy * speed;
		e.colors[slot] = color;
	}

	// The oldest released while they're dead, then the particles alive counted and the box around their middles now.
	static function settle(e:ParticleEmitter2d):Void {
		e.unsettled = false;
		var s = e.slots, n = e.capacity, clock = e.clock;
		while (e.span > 0) {
			var at = ((e.head - e.span + n) % n) * SLOT;
			if (clock - s[at + BORN] < s[at + LIFE])
				break;
			e.span--;
		}
		var box = e.reach.makeEmpty();
		var gravity = e.gravity, alive = 0;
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
			box.expand(s[at + X] + s[at + VX] * age, s[at + Y] + s[at + VY] * age + .5 * gravity * age * age);
		}
		e.aliveCount = alive;
	}

	// A particle's height over its width: the image's proportions, 1 for a dot or a failed image, or -1 while the image loads.
	static function aspectOf(e:ParticleEmitter2d):Float {
		var image = e.imageHandle;
		if (image.toInt() == 0)
			return 1;
		var data = image.resource;
		if (data != null)
			return data.width > 0 ? data.height / data.width : 1;
		return image.failed ? 1 : -1;
	}

	// The box the particles alive reach in the layer, their squares around their middles, added to a box. Returns false while the
	// particles aren't drawn: without a particle alive, at a size of 0 or while the image loads.
	static function addBounds(e:ParticleEmitter2d, box:Aabb2d):Bool {
		var aspect = aspectOf(e);
		if (e.particleCount == 0 || e.reach.isEmpty || e.size <= 0 || aspect < 0)
			return false;
		var most = e.size * (e.endScale > 1 ? e.endScale : 1);
		var halfWidth = most / 2,
			halfHeight = most * aspect / 2,
			reach = e.reach;
		box.expand(reach.minX - halfWidth, reach.minY - halfHeight);
		box.expand(reach.maxX + halfWidth, reach.maxY + halfHeight);
		return true;
	}

	// The emitter's particles written into the quad batch through the camera's view the walk computed, the oldest first: the dot, the
	// image's texture, or the white texture in magenta after the image's load failed. An image that loads isn't drawn, and an emitter
	// whose particles' box doesn't reach into the window's visible area isn't written.
	static function draw(renderer:Renderer, e:ParticleEmitter2d):Void {
		var size = e.size;
		if (e.particleCount == 0 || size <= 0)
			return;
		var quads = renderer.useQuads();
		var texture:Int, aspect = 1., failed = false;
		var image = e.imageHandle;
		if (image.toInt() == 0)
			texture = dot(renderer);
		else if (e.drawnVersion == GpuImages.version || resolve(renderer, e)) {
			texture = e.drawnTexture;
			aspect = e.drawnAspect;
		} else if (image.failed) {
			texture = quads.white();
			failed = true;
		} else
			return;
		// A particle's half sides in design pixels along the view's axes, and how far its corners reach from its middle on x and y.
		var va = Walk2d.viewA,
			vb = Walk2d.viewB,
			vc = Walk2d.viewC,
			vd = Walk2d.viewD,
			vx = Walk2d.viewTx,
			vy = Walk2d.viewTy;
		var halfWidth = size / 2, halfHeight = size * aspect / 2;
		var acrossX = va * halfWidth,
			acrossY = vb * halfWidth,
			downX = vc * halfHeight,
			downY = vd * halfHeight;
		// The most its corners reach over its life.
		var endScale = e.endScale, most = endScale > 1 ? endScale : 1.;
		var reachX = (Math.abs(acrossX) + Math.abs(downX)) * most,
			reachY = (Math.abs(acrossY) + Math.abs(downY)) * most;
		var left = Walk2d.visibleX,
			top = Walk2d.visibleY,
			right = left + Walk2d.visibleWidth,
			bottom = top + Walk2d.visibleHeight;
		// The particles' box placed through the view: its middle, and how far its corners and a particle's reach from the middle.
		var box = e.reach;
		var halfX = (box.maxX - box.minX) / 2,
			halfY = (box.maxY - box.minY) / 2;
		var boxX = box.minX + halfX, boxY = box.minY + halfY;
		var placedX = va * boxX + vc * boxY + vx,
			placedY = vb * boxX + vd * boxY + vy;
		var spanX = Math.abs(va) * halfX + Math.abs(vc) * halfY + reachX,
			spanY = Math.abs(vb) * halfX + Math.abs(vd) * halfY + reachY;
		if (placedX + spanX <= left || placedX - spanX >= right || placedY + spanY <= top || placedY - spanY >= bottom)
			return;
		var programIndex = Walk2d.programOf(quads, e.blend);
		var end = e.endColor;
		var endA = (end >> 24) & 255,
			endR = (end >> 16) & 255,
			endG = (end >> 8) & 255,
			endB = end & 255;
		var opacity = e.drawnOpacity, gravity = e.gravity, clock = e.clock;
		var s = e.slots, colors = e.colors, n = e.capacity;
		var first = (e.head - e.span + n) % n;
		for (k in 0...e.span) {
			var slot = first + k;
			if (slot >= n)
				slot -= n;
			var at = slot * SLOT;
			var age = clock - s[at + BORN], life = s[at + LIFE];
			if (age < 0 || age >= life)
				continue;
			var x = s[at + X] + s[at + VX] * age,
				y = s[at + Y] + s[at + VY] * age + .5 * gravity * age * age;
			var middleX = va * x + vc * y + vx, middleY = vb * x + vd * y + vy;
			if (middleX + reachX <= left || middleX - reachX >= right || middleY + reachY <= top || middleY - reachY >= bottom)
				continue;
			var color = 0xffff00ff, t = age / life;
			var scale = 1 + (endScale - 1) * t;
			var wideX = acrossX * scale,
				wideY = acrossY * scale,
				highX = downX * scale,
				highY = downY * scale;
			if (!failed) {
				var born = colors[slot];
				var a = (born >> 24) & 255, r = (born >> 16) & 255, g = (born >> 8) & 255, b = born & 255;
				color = Std.int(a + (endA - a) * t + .5) << 24 | Std.int(r + (endR - r) * t + .5) << 16 | Std.int(g + (endG - g) * t + .5) << 8 | Std.int(b
					+ (endB - b) * t + .5);
			}
			quads.addCorners(texture, programIndex, middleX
				- wideX
				- highX, middleY
				- wideY
				- highY, middleX
				- wideX
				+ highX, middleY
				- wideY
				+ highY,
				middleX
				+ wideX
				+ highX, middleY
				+ wideY
				+ highY, middleX
				+ wideX
				- highX, middleY
				+ wideY
				- highY, 0, 0, 1, 1, color, opacity);
		}
	}

	// The image's texture and its height over its width retained for the draws that follow. Returns false while the image isn't ready.
	static function resolve(renderer:Renderer, e:ParticleEmitter2d):Bool {
		var image = e.imageHandle.resource;
		if (image == null)
			return false;
		e.drawnTexture = renderer.useImages().texture(e.imageHandle);
		e.drawnAspect = image.width > 0 ? image.height / image.width : 1;
		e.drawnVersion = GpuImages.version;
		return true;
	}

	// The dot's texture, created at its first draw on a graphics, and forgotten after that graphics' lost context.
	static function dot(renderer:Renderer):Int {
		var graphics = renderer.graphics;
		if (dotGraphics != graphics) {
			dotGraphics = graphics;
			dotTexture = 0;
			renderer.restores.push(() -> if (dotGraphics == graphics) dotTexture = 0);
		}
		if (dotTexture == 0)
			dotTexture = graphics.createTexture(DOT, DOT, [dotTexels()]);
		return dotTexture;
	}

	// The dot's texels: white, each texel's alpha smoothstep(0, 0.5, 1 - its distance from the middle over the radius), as particle.frag's.
	static function dotTexels():Bytes {
		var pixels = Bytes.alloc(DOT * DOT * 4), half = DOT / 2;
		for (row in 0...DOT)
			for (column in 0...DOT) {
				var dx = (column + .5 - half) / half,
					dy = (row + .5 - half) / half;
				var t = (1 - Math.sqrt(dx * dx + dy * dy)) / .5;
				t = t > 0 ? (t < 1 ? t : 1) : 0;
				var at = (row * DOT + column) * 4;
				pixels.fill(at, 3, 255);
				pixels.set(at + 3, Math.round(t * t * (3 - 2 * t) * 255));
			}
		return pixels;
	}
}
