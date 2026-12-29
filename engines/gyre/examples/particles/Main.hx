import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.Scene;
import helix.services.images.ImageData;

/** Demonstrates Gyre's particles: a fountain of sparks added, smoke blended by alpha, bursts of embers where a ball lands, and still
	markers of each blend and of a sheet's pictures, in a design of 400 by 300 fitted to the window.

	A fountain on the left throws orange sparks up that fall back under gravity, glowing where they cross. Grey smoke rises and fades on
	the right. A ball bounces in fixed steps, and each landing bursts embers from one emitter, so every burst is one draw. In front, still
	particles that don't move or fade mark the blends: three opaque red squares, two added dots, blue and green, which add up to cyan where
	they overlap, and a white dot blended by half its alpha over a dark box. Above them are two pictures of a sheet, the second lit, and one
	stretched along its motion. The `quit_after_frame` option (`--quit_after_frame=60`
	natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: particles", designWidth: 400, designHeight: 300}).run(new ParticlesScene());
	}
}

/** The scene: a floor, a dark box, the fountain, the smoke, the bouncing ball and its embers, and the still markers. */
class ParticlesScene extends Scene {
	// The scene's 3D layer: its nodes and its camera.
	final world = new SceneLayer3d();

	var ball:Model3d;
	var embers:ParticleEmitter3d;
	var height = 3.;
	var speed = 0.;
	var frames = 0;

	/** Creates the scene, its background a dark blue-grey. */
	public function new() {
		super();
		background = 0xff101418;
	}

	override public function enter():Void {
		addSceneLayer(world);
		var resources = application.resources;
		world.camera.transform.position.set(0, 3, 9);
		world.camera.transform.lookAt(0, 1, 0);

		var grey = resources.createMaterial3d();
		grey.resource.color = 0xff606060;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromPlane(20, 20, 1, 1)), grey));
		var dark = resources.createMaterial3d();
		dark.resource.color = 0xff303848;
		world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(2, 1.6, .6)), dark)).transform.position.set(2.2, .8, 2);

		// A fountain of sparks, added, falling back under gravity.
		var fountain = world.root.add(new ParticleEmitter3d(400));
		fountain.transform.position.set(-3, .1, -1);
		fountain.particlesPerSecond = 200;
		fountain.minSpeed = 4;
		fountain.maxSpeed = 5;
		fountain.spread = .25;
		fountain.gravity = -9.8;
		fountain.size = .15;
		fountain.color = 0xffffb040;
		fountain.endColor = 0x00ff3010;

		// Smoke, blended by its alpha, rising slowly and fading.
		var smoke = world.root.add(new ParticleEmitter3d(120));
		smoke.transform.position.set(4.6, .2, -4);
		smoke.particlesPerSecond = 30;
		smoke.minLifetime = smoke.maxLifetime = 3;
		smoke.minSpeed = .8;
		smoke.maxSpeed = 1.2;
		smoke.spread = .5;
		smoke.gravity = .2;
		smoke.size = .8;
		smoke.color = 0xa0a0a0a0;
		smoke.endColor = 0x00606060;
		smoke.blend = Alpha;

		// A ball bouncing in fixed steps; each landing bursts embers from one emitter that emits by its bursts alone.
		var white = resources.createMaterial3d();
		white.resource.color = 0xffe0e0e0;
		ball = world.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromSphere(.3, 16, 12)), white));
		ball.transform.position.set(0, height, -3);
		embers = world.root.add(new ParticleEmitter3d(300));
		embers.particlesPerSecond = 0;
		embers.spread = Math.PI / 2;
		embers.minSpeed = 1;
		embers.maxSpeed = 3;
		embers.gravity = -6;
		embers.minLifetime = embers.maxLifetime = .8;
		embers.size = .12;
		embers.color = 0xffffe080;
		embers.endColor = 0x00ff4000;

		// The still markers: particles that don't move, last 1,000 seconds and retain their color.
		var squares = marker(Opaque, .5, 0xffd02020);
		for (i in 0...3)
			squares.burst(1, -1.2 + i * .7, .5, 3);
		var dots = marker(Add, .9, 0xff2040ff);
		dots.burst(1, -.2, 2.4, 3);
		dots.burst(1, .3, 2.4, 3, 0xff20ff40);
		var veil = marker(Alpha, .7, 0x80ffffff);
		veil.burst(1, 2.2, 1, 2.6);

		// Two pictures of a sheet of four, painted here: the third at its own color, and the fourth, white, lit by the default sun. A third
		// marker moves too slowly to be seen, stretched along its way, so it is a long bar.
		var sheet = resources.createImageData(paintSheet());
		for (i in 0...3) {
			var picture = marker(Alpha, .7, 0xffffffff);
			picture.imageHandle = sheet;
			picture.columnCount = 4;
			picture.firstFrame = i == 0 ? 2 : 3;
			picture.frameCount = 1;
			picture.lit = i == 1;
			if (i == 2) {
				picture.size = .3;
				picture.minSpeed = picture.maxSpeed = 1e-5;
				picture.spread = 0;
				picture.stretchSeconds = 1e5;
			}
			picture.burst(1, -1.2 + i * .8, 3.6, 0);
		}
		trace("the particles: a fountain, smoke, embers bursting where a ball lands, and still markers of each blend, of a sheet's pictures and lit");
	}

	// Four pictures beside each other, 16 pixels wide and high: red, green, blue and white.
	static function paintSheet():ImageData {
		var sheet = ImageData.filled(64, 16, 0xffffffff);
		for (i in 0...3)
			sheet.drawRectangle(i * 16, 0, 16, 16, [0xffff0000, 0xff00ff00, 0xff0000ff][i]);
		return sheet;
	}

	// An emitter of still particles of a blend, a size and a color, which emits by its bursts alone.
	function marker(blend:helix.gyre.BlendMode, size:Float, color:Int):ParticleEmitter3d {
		var e = world.root.add(new ParticleEmitter3d(4));
		e.particlesPerSecond = 0;
		e.minSpeed = e.maxSpeed = 0;
		e.minLifetime = e.maxLifetime = 1000;
		e.size = size;
		e.color = color;
		e.endColor = color;
		e.blend = blend;
		return e;
	}

	override public function fixedUpdate(step:Float):Void {
		speed -= 9.8 * step;
		height += speed * step;
		if (height < .3) {
			height = .3;
			speed = 6;
			embers.burst(40, 0, 0, -3);
		}
		ball.transform.position.y = height;
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
