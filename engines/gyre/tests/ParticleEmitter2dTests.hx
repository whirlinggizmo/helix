import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Node2d;
import helix.gyre.ParticleEmitter2d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.Rectangle2d;
import helix.gyre.ResourceHandle;
import helix.gyre.Sprite2d;
import helix.gyre.renderer.Emitters2d;
import helix.gyre.renderer.SceneWalk;
import helix.math.Random;
import helix.math.Trig;
import helix.platform.Blend;
import helix.services.images.ImageData;
import SceneLayer2dTests.Scene2d;

/** Checks Gyre's `ParticleEmitter2d` (SCENE2D.md step 7) over the renderer tests' fakes and their stand-in GPU that draws quads into
	pixels (`PixelGraphics`): the 2D particles installed by the first emitter, beside the 3D emitters in either order; the defaults and
	clamps; the rate's births spread over a frame and along the way a moving emitter moved, within the spread of its up direction as its
	world turns and mirrors it, at speeds between its minimum and maximum, unchanged by its scale; the seed; a burst's place in the layer and
	its color, past the capacity; particles in the layer, not following the emitter; each particle's quad where a sprite of its size at its
	place is, under a zoomed and turned camera, its color toward `endColor` over its life, gravity, and the opacity down the tree; a soft
	round dot without an image, an image's proportions, a loading, failed and reloaded image and a lost context; each blend's program; its
	place in the layer's order between sprites, one draw with sprites of its image and blend, after them by `zIndex`; culling; the bounds;
	`SceneLayer2d.pick` passing through; pause, resume, stop, the scene's pause, `Always` and an emitter that isn't visible; and the emitter
	disposed with its image's use. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class ParticleEmitter2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	// The background the scenes are cleared to.
	static inline final BACKGROUND = 0xff202020;

	static function frame(seconds = 1 / 60):Void
		SceneLayer2dTests.frame(seconds);

	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	static function at(x:Float, y:Float):Int
		return SceneLayer2dTests.at(x, y);

	static function draws():Int
		return RendererTests.graphics.draws.length;

	// The scene started with the nodes its enter adds.
	static function started(build:Scene2d->Void):Scene2d {
		var scene = new Scene2d();
		scene.onEnter = build;
		SceneLayer2dTests.start(scene);
		return scene;
	}

	// An emitter in the scene's layer's root at a place, emitting by its bursts alone.
	static function emitter(scene:Scene2d, capacity:Int, x:Float, y:Float):ParticleEmitter2d {
		var e = scene.world.root.add(new ParticleEmitter2d(capacity));
		e.transform.position.set(x, y);
		e.particlesPerSecond = 0;
		return e;
	}

	// The quads drawn this frame of a texture: the dot's when 0.
	static function quadsOf(texture = 0):Array<{floats:Array<Float>, color:Array<Int>, draw:Int}> {
		var graphics = RendererTests.graphics;
		var wanted = texture == 0 ? Emitters2d.dotTexture : texture;
		return [
			for (q in SceneLayer2dTests.quads())
				if (graphics.draws[q.draw].textures[0] == wanted) q
		];
	}

	// A quad's middle and its width and height, in design pixels, for an unturned camera.
	static function middleX(f:Array<Float>):Float
		return (f[0] + f[4]) / 2;

	static function middleY(f:Array<Float>):Float
		return (f[1] + f[5]) / 2;

	// A particle's value in its slot, by its index from the oldest alive.
	static function slot(e:ParticleEmitter2d, k:Int, value:Int):Float
		return e.slots[((e.head - e.span + k + e.capacity * 2) % e.capacity) * Emitters2d.SLOT + value];

	// Where a particle is now in the layer, by its index from the oldest alive.
	static function placeX(e:ParticleEmitter2d, k:Int):Float {
		var age = e.clock - slot(e, k, Emitters2d.BORN);
		return slot(e, k, Emitters2d.X) + slot(e, k, Emitters2d.VX) * age;
	}

	static function placeY(e:ParticleEmitter2d, k:Int):Float {
		var age = e.clock - slot(e, k, Emitters2d.BORN);
		return slot(e, k, Emitters2d.Y) + slot(e, k, Emitters2d.VY) * age + .5 * e.gravity * age * age;
	}

	static function speedOf(e:ParticleEmitter2d, k:Int):Float {
		var vx = slot(e, k, Emitters2d.VX), vy = slot(e, k, Emitters2d.VY);
		return Math.sqrt(vx * vx + vy * vy);
	}

	// The angle between a particle's velocity and a direction, in radians.
	static function angleFrom(e:ParticleEmitter2d, k:Int, x:Float, y:Float):Float {
		var vx = slot(e, k, Emitters2d.VX), vy = slot(e, k, Emitters2d.VY);
		var cos = (vx * x + vy * y) / (Math.sqrt(vx * vx + vy * vy) * Math.sqrt(x * x + y * y));
		return Math.acos(cos > 1 ? 1 : cos < -1 ? -1 : cos);
	}

	static function installation():Void {
		var e:ParticleEmitter2d = null;
		var scene = started(s -> {});
		frame();
		check(!Emitters2d.installed && Application.advanceEmitters == null && SceneWalk.collectEmitter == null,
			"the 2D particles aren't installed before an emitter is created");
		e = emitter(scene, 20, 50, 40);
		check(Emitters2d.installed && Application.advanceEmitters != null, "the first 2D emitter installs the 2D particles");
		check(SceneWalk.collectEmitter == null, "and not the 3D particles");
		e.dispose();
		e = new ParticleEmitter2d(20);
		check(e.capacity == 20 && e.state == Playing && e.particlesPerSecond == 20 && e.minLifetime == 1 && e.maxLifetime == 1 && e.endScale == 1
			&& e.minSpeed == 50 && e.maxSpeed == 100,
			"an emitter's defaults: playing, 20 a second, a second each, 50 to 100 units a second");
		check(near(e.spread, Math.PI / 4) && e.size == 6 && e.color == 0xffffffff && e.endColor == 0x00ffffff && e.blend == Add && e.gravity == 0
			&& e.imageHandle.toInt() == 0,
			"the rest of the defaults: a quarter of pi, 6 units, white fading to clear, added, without gravity or an image");
		e.particlesPerSecond = -1;
		e.minLifetime = e.maxLifetime = -2;
		e.spread = 4;
		e.size = -1;
		check(e.particlesPerSecond == 0 && e.minLifetime == 0 && e.maxLifetime == 0 && near(e.spread, Math.PI) && e.size == 0,
			"particles a second, lifetime and size clamp to 0, spread to pi");
		e.spread = -1;
		check(e.spread == 0, "spread clamps to 0");
		check(new ParticleEmitter2d(0).capacity == 1 && new ParticleEmitter2d(-5).capacity == 1, "the capacity clamps to 1");
		// A 3D emitter after a 2D one: both advance after the scene's update.
		var flat = scene.world.root.add(new ParticleEmitter2d(10));
		var space = scene.addSceneLayer(new SceneLayer3d());
		space.visible = false;
		var deep = space.root.add(new ParticleEmitter3d(10));
		deep.particlesPerSecond = 0;
		check(SceneWalk.collectEmitter != null, "a 3D emitter after a 2D one installs the 3D particles");
		var flatClock = flat.clock, deepClock = deep.clock;
		frame();
		check(flat.clock > flatClock && deep.clock > deepClock, "and both advance");
		e.dispose();
	}

	static function rate():Void {
		var e:ParticleEmitter2d = null;
		var scene = started(s -> {
			e = s.world.root.add(new ParticleEmitter2d(100));
			e.transform.position.set(50, 40);
		});
		// The camera zoomed out, so every particle alive is in the view.
		var camera = scene.world.camera;
		camera.transform.position.set(50, 0);
		camera.zoom = .25;
		for (_ in 0...60)
			frame();
		check(e.particleCount >= 19 && e.particleCount <= 21, 'a second at 20 a second leaves about 20 alive (${e.particleCount})');
		drawn();
		var quads = quadsOf();
		check(quads.length == e.particleCount, 'a quad a particle alive (${quads.length} of ${e.particleCount})');
		check(draws() == 1, 'the particles are one draw (${draws()})');
		var placed = true, squares = true;
		var window = new helix.math.Vector2();
		for (k in 0...quads.length) {
			var f = quads[k].floats;
			scene.world.computeWindowPoint(placeX(e, k), placeY(e, k), window);
			if (!near(middleX(f), window.x, 1e-3) || !near(middleY(f), window.y, 1e-3))
				placed = false;
			if (!near(f[6] - f[0], 6 * .25) || !near(f[3] - f[1], 6 * .25) || f[2] != f[0] || f[7] != f[1])
				squares = false;
		}
		check(placed, "each quad is at its particle's place through the camera, the oldest first");
		check(squares, "each quad is an unturned square 6 units wide, at the camera's zoom");
		var within = true, speeds = true;
		for (k in 0...e.span) {
			if (angleFrom(e, k, 0, -1) > Math.PI / 4 + 1e-6)
				within = false;
			var speed = speedOf(e, k);
			if (speed < 50 - 1e-6 || speed > 100 + 1e-6)
				speeds = false;
			if (!near(slot(e, k, Emitters2d.LIFE), 1) || e.colors[(e.head - e.span + k + e.capacity) % e.capacity] != 0xffffffff)
				speeds = false;
		}
		check(within, "a particle starts within a quarter of pi of the emitter's up direction, upward on the screen");
		check(speeds, "a particle starts at 50 to 100 units a second, lasts a second and is white");
		// The births of a frame spread over its time: at 600 a second, ten a frame a sixtieth of a second apart.
		e.particlesPerSecond = 600;
		frame();
		var times = [for (k in 0...10) slot(e, e.span - 10 + k, Emitters2d.BORN)];
		var even = true;
		for (k in 1...10)
			if (!near(times[k] - times[k - 1], 1 / 600, 1e-9))
				even = false;
		check(even && near(times[9], e.clock, 1e-9), 'a frame\'s births are spread evenly over its time ($times)');
		// A moving emitter's births are spread along the way it moved.
		e.transform.position.x = 60;
		frame();
		var xs = [for (k in 0...10) slot(e, e.span - 10 + k, Emitters2d.X)];
		check(near(xs[0], 51) && near(xs[4], 55) && near(xs[9], 60), 'a moving emitter\'s births are spread along its way ($xs)');
		// The particles stay on their paths when the emitter moves.
		e.particlesPerSecond = 0;
		var before = placeX(e, 0);
		e.transform.position.x = 90;
		drawn();
		scene.world.computeWindowPoint(placeX(e, 0), placeY(e, 0), window);
		check(near(middleX(quadsOf()[0].floats), window.x, 1e-3) && near(placeX(e, 0), before + slot(e, 0, Emitters2d.VX) / 60, 1e-4),
			"a particle doesn't follow the emitter as it moves");
	}

	static function directions():Void {
		var parent:Node2d = null, e:ParticleEmitter2d = null;
		started(s -> {
			parent = s.world.root.add(new Node2d());
			e = parent.add(new ParticleEmitter2d(50));
			e.particlesPerSecond = 0;
			e.spread = 0;
			e.minSpeed = e.maxSpeed = 50;
		});
		e.burst(1, 0, 0);
		check(near(slot(e, 0, Emitters2d.VX), 0, 1e-9)
			&& near(slot(e, 0, Emitters2d.VY), -50, 1e-9), "an unturned emitter's particles start upward");
		e.transform.rotation = Math.PI / 2;
		e.burst(1, 0, 0);
		var k = e.span - 1;
		check(near(slot(e, k, Emitters2d.VX), 50, 1e-6) && near(slot(e, k, Emitters2d.VY), 0, 1e-6),
			"turned a quarter clockwise, its particles start to the right");
		parent.transform.rotation = Math.PI / 2;
		e.burst(1, 0, 0);
		k = e.span - 1;
		check(near(slot(e, k, Emitters2d.VX), 0, 1e-6)
			&& near(slot(e, k, Emitters2d.VY), 50, 1e-6), "a parent's turn adds to the emitter's");
		parent.transform.rotation = 0;
		e.transform.rotation = 0;
		e.transform.scale.set(3, -1);
		e.burst(1, 0, 0);
		k = e.span - 1;
		check(near(slot(e, k, Emitters2d.VX), 0, 1e-6) && near(slot(e, k, Emitters2d.VY), 50, 1e-6),
			"a negative scale on y mirrors the up direction, and the scale doesn't change the speed");
		// Through the rate, the direction is read from where the emitter is drawn.
		e.transform.scale.set(1, 1);
		e.transform.rotation = -Math.PI / 2;
		e.particlesPerSecond = 600;
		frame();
		k = e.span - 1;
		check(near(slot(e, k, Emitters2d.VX), -50, 1e-6) && near(slot(e, k, Emitters2d.VY), 0, 1e-6),
			"the rate's particles start along the drawn up direction");
		// The spread: an angle either side of the up direction, uniform, every direction at pi.
		e.particlesPerSecond = 0;
		e.transform.rotation = 0;
		e.spread = Math.PI / 6;
		e.burst(40, 0, 0);
		var widest = 0., left = 0, right = 0;
		for (k in e.span - 40...e.span) {
			var angle = angleFrom(e, k, 0, -1);
			if (angle > widest)
				widest = angle;
			if (slot(e, k, Emitters2d.VX) < 0)
				left++;
			else
				right++;
		}
		check(widest <= Math.PI / 6 + 1e-6 && widest > Math.PI / 8 && left > 5 && right > 5,
			'a spread of a sixth of pi starts particles within it on both sides ($widest, $left, $right)');
		e.spread = Math.PI;
		e.burst(50, 0, 0);
		var down = 0;
		for (k in e.span - 50...e.span)
			if (angleFrom(e, k, 0, -1) > Math.PI / 2)
				down++;
		check(down > 10 && down < 40, 'a spread of pi starts particles in every direction ($down of 50 downward)');
		// The seed: the count of 2D emitters created, and the random numbers drawn through Trig, the angle before the speed.
		var seeded = new ParticleEmitter2d(4);
		var random = new Random(Emitters2d.created);
		seeded.spread = Math.PI / 2;
		seeded.minSpeed = 10;
		seeded.maxSpeed = 20;
		seeded.burst(1, 0, 0);
		var angle = Math.PI / 2 * (2 * random.nextFloat() - 1);
		var speed = 10 + 10 * random.nextFloat();
		check(seeded.slots[Emitters2d.VX] == Trig.sin(angle) * speed && seeded.slots[Emitters2d.VY] == -Trig.cos(angle) * speed,
			"an emitter's random numbers are seeded by the count of 2D emitters created, its angle drawn through Trig");
		seeded.dispose();
	}

	static function bursts():Void {
		var parent:Node2d = null, e:ParticleEmitter2d = null;
		started(s -> {
			parent = s.world.root.add(new Node2d());
			parent.transform.position.set(30, 30);
			e = parent.add(new ParticleEmitter2d(10));
			e.particlesPerSecond = 0;
			e.minSpeed = e.maxSpeed = 0;
			e.minLifetime = e.maxLifetime = 1000;
		});
		frame();
		check(e.particleCount == 0, "an emitter at 0 particles a second doesn't emit");
		e.burst(4, 10, 20, 0xffff8000);
		check(e.particleCount == 4, "a burst's particles are alive at once");
		drawn();
		var quads = quadsOf();
		check(quads.length == 4 && near(middleX(quads[0].floats), 10) && near(middleY(quads[0].floats), 20),
			"a burst's particles start at its point in the layer, not under the emitter's parent");
		check(quads[0].color.join(",") == "255,128,0,255", 'a burst\'s color is used in place of the emitter\'s (${quads[0].color})');
		e.burst(15, 0, 0);
		check(e.particleCount == 10 && e.span == 10, "past the capacity, the oldest particles are replaced");
		e.burst(0, 0, 0);
		e.burst(-3, 0, 0);
		check(e.particleCount == 10, "a burst of 0 or fewer doesn't emit");
	}

	static function drawing():Void {
		var parent:Node2d = null,
			e:ParticleEmitter2d = null,
			sprite:Sprite2d = null;
		var scene = started(s -> {
			parent = s.world.root.add(new Node2d());
			e = parent.add(new ParticleEmitter2d(10));
			e.particlesPerSecond = 0;
			e.minSpeed = e.maxSpeed = 0;
			e.minLifetime = e.maxLifetime = 1000;
			e.size = 8;
			sprite = s.world.root.add(new Sprite2d());
			sprite.width = sprite.height = 8;
			sprite.transform.position.set(40, 30);
		});
		e.burst(1, 40, 30);
		// Under a zoomed, turned camera, a particle's quad is where an imageless sprite of its size at its place is.
		scene.world.camera.zoom = 2;
		scene.world.camera.transform.rotation = .3;
		drawn();
		var particle = quadsOf()[0].floats,
			square = quadsOf(RendererTests.app.renderer.useQuads().white())[0].floats;
		var same = true;
		for (i in 0...8)
			if (!near(particle[i], square[i], 1e-4))
				same = false;
		check(same, 'under a zoomed, turned camera, a particle\'s quad is a sprite\'s of its size at its place ($particle, $square)');
		scene.world.camera.zoom = 1;
		scene.world.camera.transform.rotation = 0;
		sprite.visible = false;
		// The color toward endColor over the particle's life, and the opacity down the tree.
		e.minLifetime = e.maxLifetime = 1;
		e.color = 0xffff0000;
		e.endColor = 0x000000ff;
		e.stop();
		e.burst(1, 50, 40);
		for (_ in 0...29)
			frame();
		drawn();
		var color = quadsOf()[0].color;
		check(Math.abs(color[0] - 128) <= 3 && color[1] == 0 && Math.abs(color[2] - 128) <= 3 && Math.abs(color[3] - 128) <= 3,
			'halfway through its life, a particle\'s color is halfway to endColor ($color)');
		parent.opacity = .5;
		drawn();
		color = quadsOf()[0].color;
		check(Math.abs(color[3] - 62) <= 3, 'its alpha is multiplied by the opacity down the tree ($color)');
		parent.opacity = 1;
		// Gravity, downward, and the bounds around the particles.
		e.stop();
		e.minLifetime = e.maxLifetime = 10;
		e.gravity = 100;
		e.endColor = e.color;
		e.burst(1, 50, 10);
		for (_ in 0...30)
			frame();
		drawn();
		var age = e.clock - slot(e, 0, Emitters2d.BORN);
		check(near(middleY(quadsOf()[0].floats), 10 + 50 * age * age, 1e-3), 'gravity pulls a particle downward (${middleY(quadsOf()[0].floats)})');
		var box = e.computeBounds(new Aabb2d());
		check(box != null
			&& near(box.centerX, 50)
			&& near(box.centerY, 10 + 50 * age * age, 1e-3)
			&& near(box.width, 8)
			&& near(box.height, 8),
			'the bounds are the particles\' squares where they are now (${box.minX}, ${box.minY}, ${box.maxX}, ${box.maxY})');
		check(parent.computeBounds() != null && near(parent.computeBounds().width, 8), "a parent's bounds contain them");
		// A soft round dot: opaque in its middle, fading to its edge, clear at its corners.
		e.stop();
		e.gravity = 0;
		e.size = 20;
		e.color = e.endColor = 0xffffffff;
		e.blend = Alpha;
		e.burst(1, 50, 40);
		drawn();
		check(at(50, 40) == 0xffffffff, 'a dot\'s middle is its color (${StringTools.hex(at(50, 40))})');
		var edge = at(57, 40) & 0xff;
		check(edge > 0x20 && edge < 0xff, 'it fades toward its edge (${StringTools.hex(at(57, 40))})');
		check(at(59, 49) == BACKGROUND && at(41, 31) == BACKGROUND, "and its corners are clear");
		// Each blend's program.
		var blends:Array<Int> = [];
		for (mode in ([Alpha, Add, Opaque] : Array<helix.gyre.BlendMode>)) {
			e.blend = mode;
			drawn();
			blends.push((RendererTests.graphics.draws[quadsOf()[0].draw].pipeline.blend : Int));
		}
		check(blends[0] == (Blend.ALPHA : Int) && blends[1] == (Blend.ADDITIVE : Int) && blends[2] == (Blend.OPAQUE : Int),
			"particles are drawn by alpha, added or opaque, as their blend");
		check(e.particleCount == 1 && e.computeBounds() != null, "the particle remains");
		e.size = 0;
		drawn();
		check(quadsOf().length == 0 && e.computeBounds() == null, "particles of size 0 aren't drawn or bounded");
	}

	static function images():Void {
		var wide:ParticleEmitter2d = null,
			failed:ParticleEmitter2d = null,
			loading:ParticleEmitter2d = null;
		var image:ResourceHandle<ImageData> = ResourceHandle.none;
		var scene = started(s -> {
			image = SceneLayer2dTests.filled(4, 2, 0xff00ff00);
			wide = s.world.root.add(new ParticleEmitter2d(10, image));
			failed = s.world.root.add(new ParticleEmitter2d(10, RendererTests.app.resources.loadImageData("bad.png")));
			for (e in [wide, failed]) {
				e.particlesPerSecond = 0;
				e.minSpeed = e.maxSpeed = 0;
				e.minLifetime = e.maxLifetime = 1000;
				e.endColor = e.color;
				e.size = 10;
			}
		});
		for (_ in 0...4)
			frame();
		wide.burst(1, 20, 20);
		failed.burst(1, 70, 40);
		drawn();
		var green = quadsOf(wide.drawnTexture);
		check(green.length == 1 && near(green[0].floats[6] - green[0].floats[0], 10) && near(green[0].floats[3] - green[0].floats[1], 5),
			"a particle of an image 4 by 2 is 10 units wide and 5 high");
		check(at(20, 20) == 0xff00ff00 && at(20, 23) == BACKGROUND, "and draws the image");
		var box = wide.computeBounds();
		check(near(box.width, 10) && near(box.height, 5), "its bounds are the image's proportions");
		check(at(70, 40) == 0xffff00ff && at(74, 44) == 0xffff00ff && at(76, 40) == BACKGROUND, "a failed image's particles are magenta squares");
		RendererTests.decoder.hold = true;
		loading = scene.world.root.add(new ParticleEmitter2d(10, RendererTests.app.resources.loadImageData("b.png")));
		loading.particlesPerSecond = 0;
		loading.minSpeed = loading.maxSpeed = 0;
		loading.burst(1, 50, 60);
		drawn();
		check(loading.particleCount == 1 && at(50, 60) == BACKGROUND && loading.computeBounds() == null,
			"the particles of an image that loads move and aren't drawn or bounded");
		RendererTests.decoder.hold = false;
		for (_ in 0...3)
			frame();
		drawn();
		check(loading.drawnTexture != 0 && quadsOf(loading.drawnTexture).length == 1, "once loaded, they are drawn");
		// A changed asset and a lost context: the particles draw the new copies.
		RendererTests.files.files.set("late.png", Bytes.ofString("4x4 ff0000ff"));
		var late = scene.world.root.add(new ParticleEmitter2d(10, RendererTests.app.resources.loadImageData("late.png")));
		late.particlesPerSecond = 0;
		late.minSpeed = late.maxSpeed = 0;
		late.minLifetime = late.maxLifetime = 1000;
		late.endColor = late.color;
		late.size = 10;
		for (_ in 0...4)
			frame();
		late.burst(1, 50, 20);
		drawn();
		check(at(50, 20) == 0xff0000ff, "a particle draws its loaded image");
		var first = late.drawnTexture;
		RendererTests.files.files.set("late.png", Bytes.ofString("4x4 ff00ff00"));
		RendererTests.app.assets.notifyChanged("late.png");
		for (_ in 0...3)
			frame();
		drawn();
		check(late.drawnTexture != first && at(50, 20) == 0xff00ff00, "after a hot reload the particles draw the new image's copy");
		var dotEmitter = scene.world.root.add(new ParticleEmitter2d(4));
		dotEmitter.particlesPerSecond = 0;
		dotEmitter.burst(1, 50, 50);
		drawn();
		var dot = Emitters2d.dotTexture;
		check(dot != 0 && quadsOf().length == 1, "a dot is drawn");
		RendererTests.events.next.push(GraphicsRestored);
		drawn();
		check(Emitters2d.dotTexture != dot && Emitters2d.dotTexture != 0 && quadsOf().length == 1, "after a lost context the dot is created again and drawn");
		// The image's use, ended when the emitter is disposed.
		var entry = helix.gyre.ResourceTable.entryOf(wide.imageHandle.toInt());
		var uses = entry.uses;
		wide.imageHandle = ResourceHandle.none;
		check(entry.uses == uses - 1 && wide.imageHandle.toInt() == 0, "another image assigned ends the image's use");
		wide.imageHandle = image;
		wide.dispose();
		check(entry.uses == uses - 1 && wide.disposed, "a disposed emitter ends its image's use");
		frame();
		check(Emitters2d.emitters.indexOf(wide) < 0, "a disposed emitter is forgotten");
	}

	static function order():Void {
		var a:Sprite2d = null, b:Sprite2d = null, e:ParticleEmitter2d = null;
		var image:ResourceHandle<ImageData> = ResourceHandle.none;
		started(s -> {
			image = SceneLayer2dTests.filled(2, 2, 0xffffffff);
			a = s.world.root.add(new Sprite2d(image));
			e = s.world.root.add(new ParticleEmitter2d(10));
			b = s.world.root.add(new Sprite2d(image));
			a.transform.position.set(20, 20);
			b.transform.position.set(80, 20);
			e.particlesPerSecond = 0;
			e.minSpeed = e.maxSpeed = 0;
			e.minLifetime = e.maxLifetime = 1000;
		});
		e.burst(3, 50, 40);
		drawn();
		check(draws() == 3 && quadsOf()[0].draw == 1, 'dots between two sprites of one image are drawn between them: three draws (${draws()})');
		e.imageHandle = image;
		e.blend = Alpha;
		drawn();
		check(draws() == 1 && quadsOf(e.drawnTexture).length == 5, 'particles of the sprites\' image and blend are one draw with them (${draws()})');
		var mine = [for (q in quadsOf(e.drawnTexture)) q.floats[0]];
		check(near(mine[0], a.drawnWorld.tx - 1) && near(mine[4], b.drawnWorld.tx - 1), "in the tree's order");
		e.blend = Add;
		drawn();
		check(draws() == 3, "added, they are a draw between the sprites' two");
		e.zIndex = 1;
		drawn();
		var last = quadsOf(e.drawnTexture)[4];
		check(draws() == 2 && last.draw == 1 && near(last.floats[0], 47), "with a z index above theirs, they are drawn after both sprites");
		e.zIndex = 0;
		e.transform.position.y = 10;
		a.parent.sortChildrenByY = true;
		drawn();
		var firstQuad = quadsOf(e.drawnTexture)[0];
		check(draws() == 2 && firstQuad.draw == 0 && near(firstQuad.floats[0], 47), "sorted by y, the emitter is placed by its own y");
	}

	static function scaling():Void {
		var e:ParticleEmitter2d = null;
		started(s -> e = emitter(s, 10, 50, 40));
		e.minSpeed = e.maxSpeed = 0;
		e.minLifetime = e.maxLifetime = 1;
		e.size = 8;
		e.endScale = 0;
		e.burst(1, 50, 40);
		var width = () -> {
			var f = quadsOf()[0].floats;
			return Math.abs(f[4] - f[0]) + Math.abs(f[5] - f[1]);
		};
		drawn(0);
		var whole = width();
		drawn(.25);
		drawn(.25);
		check(near(width(), whole / 2, 1e-3), 'half through its life, a particle that shrinks away is half its size (${width()} of $whole)');
		e.endScale = 3;
		drawn(0);
		check(near(width(), whole * 2, 1e-3), "and one that grows to three times is twice it");
	}

	static function culling():Void {
		var e:ParticleEmitter2d = null;
		var scene = started(s -> {
			e = s.world.root.add(new ParticleEmitter2d(10));
			e.particlesPerSecond = 0;
			e.minSpeed = e.maxSpeed = 0;
			e.minLifetime = e.maxLifetime = 1000;
		});
		e.burst(2, 50, 40);
		e.burst(3, 500, 40);
		drawn();
		check(quadsOf().length == 2, 'the particles outside the view aren\'t written (${quadsOf().length})');
		e.stop();
		e.burst(3, 500, 40);
		drawn();
		check(draws() == 0, "an emitter whose particles are outside the view isn't drawn");
		scene.world.camera.transform.position.set(500, 40);
		drawn();
		check(quadsOf().length == 3, "they are drawn once the camera moves to them");
		e.stop();
		drawn();
		check(draws() == 0, "an emitter without particles isn't drawn");
	}

	static function picking():Void {
		var ground:Rectangle2d = null, e:ParticleEmitter2d = null;
		var scene = started(s -> {
			ground = s.world.root.add(new Rectangle2d(100, 20));
			ground.transform.position.set(50, 60);
			e = s.world.root.add(new ParticleEmitter2d(10));
			e.particlesPerSecond = 0;
			e.minSpeed = e.maxSpeed = 0;
			e.size = 30;
			e.minLifetime = e.maxLifetime = 1000;
		});
		e.burst(1, 50, 60);
		e.burst(1, 50, 20);
		drawn();
		check(scene.world.pick(50, 60) == ground && scene.world.pick(50, 20) == null,
			"SceneLayer2d.pick returns the node under an emitter's particles, and doesn't return the emitter");
	}

	static function states():Void {
		var e:ParticleEmitter2d = null;
		var scene = started(s -> {
			e = s.world.root.add(new ParticleEmitter2d(100));
			e.transform.position.set(50, 40);
			e.minSpeed = e.maxSpeed = 10;
		});
		for (_ in 0...10)
			frame();
		var clock = e.clock, count = e.particleCount;
		e.pause();
		check(e.state == Paused, "pause pauses");
		for (_ in 0...10)
			frame();
		check(e.clock == clock && e.particleCount == count, "a paused emitter's particles stay where they are");
		drawn();
		check(quadsOf().length == count, "a paused emitter's particles are drawn");
		e.burst(2, 50, 40);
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
		e.processMode = Inherit;
		scene.world.processMode = Always;
		clock = e.clock;
		frame();
		check(e.clock > clock, "as does one in a layer running Always");
		scene.world.processMode = Inherit;
		scene.paused = false;
		e.stop();
		check(e.state == Stopped && e.particleCount == 0, "stop removes the particles alive");
		for (_ in 0...5)
			frame();
		check(e.particleCount == 0, "a stopped emitter doesn't emit");
		e.burst(3, 50, 40);
		clock = e.clock;
		frame();
		check(e.particleCount == 3 && e.clock > clock, "a burst after stop is emitted and moves");
		e.play();
		check(e.state == Playing, "play starts the rate again");
		e.visible = false;
		clock = e.clock;
		drawn();
		check(e.clock > clock && quadsOf().length == 0, "an emitter that isn't visible advances and isn't drawn");
		e.visible = true;
		drawn();
		check(quadsOf().length == e.particleCount, "it is drawn once visible again");
		var removed = scene.world.root.add(new ParticleEmitter2d(10));
		scene.world.root.remove(removed);
		clock = removed.clock;
		frame();
		check(removed.clock == clock, "an emitter outside the scene's layers doesn't advance");
		count = e.particleCount;
		e.dispose();
		e.burst(1, 0, 0);
		e.play();
		check(e.particleCount == count && e.disposed, "a disposed emitter refuses its calls");
	}

	static function main():Void {
		installation();
		rate();
		directions();
		bursts();
		drawing();
		images();
		order();
		scaling();
		culling();
		picking();
		states();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
