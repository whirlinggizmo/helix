import helix.gyre.Application;
import helix.gyre.Circle2d;
import helix.gyre.Layer2d;
import helix.gyre.Line2d;
import helix.gyre.Polygon2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.Text2d;
import helix.math.Vector2;

/** Demonstrates Gyre's 2D shapes and texts, drawn without an image, in a design of 400 by 300 fitted to the window.

	A rectangle is the ground, a concave polygon a hill on it, a circle the sun with an outlined circle around it, and a small circle
	orbits the sun. A line through three points is a kite's string. A square outlined in orange turns in the middle with a text turning
	with it, a title is centred at the top, and "HELIX" is at the left in the built-in font. The `quit_after_frame` option
	(`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: 2D shapes", designWidth: 400, designHeight: 300}).run(new ShapesScene());
	}
}

/** The scene: the ground, the hill, the sun and its ring, an orbiting circle, a kite's string, a turning square with its text, a title
	and a word. */
class ShapesScene extends Scene {
	// The scene's 2D layer: its nodes and its camera, which displays the layer's origin at the window's top left.
	final world = new Layer2d();
	var frames = 0;
	var spinner:Rectangle2d;
	var moon:Circle2d;
	var seconds = 0.;

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		addLayer(world);
		var root = world.root;

		var ground = root.add(new Rectangle2d(400, 60, 0xff2a9d8f));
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

		var sun = root.add(new Circle2d(30, 0xffe9c46a));
		sun.transform.position.set(330, 70);
		var ring = sun.add(new Circle2d(42, 0xfff4a261));
		ring.outlineWidth = 4;
		moon = sun.add(new Circle2d(6, 0xfff1faee));

		var string = root.add(new Line2d([new Vector2(60, 100), new Vector2(110, 60), new Vector2(160, 110)]));
		string.width = 3;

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

		trace("the 2D shapes: a ground, a hill, a sun with its ring and moon, a string, a turning square and texts");
	}

	override public function update(delta:Float):Void {
		seconds += delta;
		spinner.transform.rotation = seconds;
		moon.transform.position.set(Math.cos(seconds) * 55, Math.sin(seconds) * 55);
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
