import helix.gyre.Application;
import helix.gyre.Circle2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Line2d;
import helix.gyre.Node2d;
import helix.gyre.ParticleEmitter2d;
import helix.gyre.Polygon2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.Text2d;
import helix.math.Vector2;

/** Demonstrates Gyre's 2D shapes, texts and particles, drawn without an image, in a design of 400 by 300 fitted to the window.

	A rectangle is the ground, a concave polygon a hill on it, a circle the sun with an outlined circle around it, and a small circle
	orbits the sun. A line through three points is a kite's string. A particle emitter at the hill's peak is a fountain of sparks falling
	back under gravity and fading from gold to red, and three still particles of another emitter are stars, each a soft round dot. A square outlined in orange turns in the middle with a text turning
	with it, a title is centred at the top, and "HELIX" is at the left in the built-in font.

	A small ring, the probe, moves across the square until the mouse or a finger is in the window (`Application.pointer`), and then
	follows it, thicker while pressed. The node drawn under the probe (`SceneLayer2d.pick`) is drawn at half its opacity: the
	square's outline, its text, but not the square's hollow middle. The probe isn't pickable, so it isn't returned itself. At the first
	update, the names of the nodes at six places are printed. The `quit_after_frame` option
	(`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: 2D shapes", designWidth: 400, designHeight: 300}).run(new ShapesScene());
	}
}

/** The scene: the ground, the hill, a fountain of sparks and three stars, the sun and its ring, an orbiting circle, a kite's string, a
	turning square with its text, a title and a word, and a probe at the pointer picking the node under it. */
class ShapesScene extends Scene {
	// The scene's 2D layer: its nodes and its camera, which displays the layer's origin at the window's top left.
	final world = new SceneLayer2d();
	var frames = 0;
	var spinner:Rectangle2d;
	var moon:Circle2d;
	var seconds = 0.;
	var probe:Circle2d;
	// The node under the probe, drawn at half its opacity, or null; and the probe's place in the window's design pixels.
	var highlighted:Node2d = null;
	final place = new Vector2();

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		addSceneLayer(world);
		var root = world.root;

		var ground = root.add(new Rectangle2d(400, 60, 0xff2a9d8f));
		ground.name = "ground";
		ground.anchorX = ground.anchorY = 0;
		ground.transform.position.set(0, 240);

		var hill = root.add(new Polygon2d([
			new Vector2(150, 240),
			new Vector2(200, 170),
			new Vector2(230, 200),
			new Vector2(260, 150),
			new Vector2(320, 240)
		]));
		hill.color = 0xff588157;
		hill.name = "hill";

		var sparks = root.add(new ParticleEmitter2d(200));
		sparks.transform.position.set(260, 150);
		sparks.particlesPerSecond = 60;
		sparks.minSpeed = 40;
		sparks.maxSpeed = 80;
		sparks.spread = Math.PI / 6;
		sparks.gravity = 120;
		sparks.minLifetime = sparks.maxLifetime = 1.2;
		sparks.size = 4;
		sparks.color = 0xffffd166;
		sparks.endColor = 0x00e76f51;

		// Still particles: emitted once, without a speed, lasting a million seconds in one color.
		var stars = root.add(new ParticleEmitter2d(3));
		stars.particlesPerSecond = 0;
		stars.minSpeed = stars.maxSpeed = 0;
		stars.minLifetime = stars.maxLifetime = 1000000;
		stars.endColor = stars.color;
		for (place in [[24., 40.], [140., 36.], [110., 140.]])
			stars.burst(1, place[0], place[1]);

		var sun = root.add(new Circle2d(30, 0xffe9c46a));
		sun.transform.position.set(330, 70);
		sun.name = "sun";
		var ring = sun.add(new Circle2d(42, 0xfff4a261));
		ring.outlineWidth = 4;
		ring.name = "ring";
		moon = sun.add(new Circle2d(6, 0xfff1faee));
		moon.transform.position.set(55, 0);
		moon.name = "moon";

		var string = root.add(new Line2d([new Vector2(60, 100), new Vector2(110, 60), new Vector2(160, 110)]));
		string.width = 3;
		string.name = "string";

		spinner = root.add(new Rectangle2d(40, 40, 0xffe76f51));
		spinner.outlineWidth = 3;
		spinner.transform.position.set(200, 120);
		var label = spinner.add(new Text2d("spin"));
		label.size = 10;

		var title = root.add(new Text2d("Shapes and text, without an image"));
		title.transform.position.set(200, 16);
		title.color = 0xffe9c46a;

		var word = root.add(new Text2d("HELIX"));
		word.anchorX = word.anchorY = 0;
		word.transform.position.set(20, 200);

		probe = root.add(new Circle2d(4, 0xffffffff));
		probe.outlineWidth = 1.5;
		probe.pickable = false;

		trace("the 2D shapes: a ground, a hill, a fountain of sparks, stars, a sun with its ring and moon, a string, a turning square and texts");
	}

	override public function update(delta:Float):Void {
		if (frames == 0)
			printPicks();
		seconds += delta;
		spinner.transform.rotation = seconds;
		moon.transform.position.set(Math.cos(seconds) * 55, Math.sin(seconds) * 55);
		// The probe is at the pointer while it is present, and otherwise crosses the square and its text. The node under it is drawn at
		// half its opacity.
		var pointer = application.pointer;
		if (pointer.present) {
			world.computeWorldPoint(pointer.x, pointer.y, place);
			probe.transform.position.set(place.x, place.y);
		} else
			probe.transform.position.set(200 + Math.cos(seconds * 1.3) * 30, 120 + Math.sin(seconds * 2.6) * 12);
		probe.outlineWidth = pointer.down ? 3 : 1.5;
		if (highlighted != null)
			highlighted.opacity = 1;
		world.computeWindowPoint(probe.transform.position.x, probe.transform.position.y, place);
		highlighted = world.pick(place.x, place.y);
		if (highlighted != null)
			highlighted.opacity = .5;
		var last = application.config.getInt("quit_after_frame", -1);
		frames++;
		if (last > 0 && frames >= last)
			application.quit();
	}

	// The nodes at six places of the layer printed: the ground, the hill, the sun's middle, its ring, the string, and between the sun and
	// its ring, where the sky is drawn in the ring's hollow.
	function printPicks():Void {
		var names = [];
		for (p in [[100., 270.], [200., 220.], [330., 70.], [370., 70.], [85., 80.], [364., 70.]]) {
			world.computeWindowPoint(p[0], p[1], place);
			var node = world.pick(place.x, place.y);
			names.push(node != null ? node.name : "the sky");
		}
		trace('the nodes at six places: ${names.join(", ")}');
	}
}
