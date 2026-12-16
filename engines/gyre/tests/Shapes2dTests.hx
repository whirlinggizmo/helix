import helix.geometry.Aabb2d;
import helix.gyre.Circle2d;
import helix.gyre.Line2d;
import helix.gyre.Node2d;
import helix.gyre.Polygon2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Sprite2d;
import helix.gyre.Text2d;
import helix.math.Vector2;
import SceneLayer2dTests.Scene2d;

/** Checks Gyre's 2D shapes (SCENE2D.md step 5) over the renderer tests' fakes and their stand-in GPU that draws quads into pixels
	(`PixelGraphics`): a rectangle filled and outlined inside its edges, at its anchor, turned, its color and the opacity down the tree;
	a circle filled and outlined, its segments read from its radius as drawn, scaled into an ellipse; a line's segments, its miter joints,
	a sharp joint bevelled, closed, translucent without blending twice at a joint, its points moved and added in place, repeated points
	skipped; a polygon convex and concave in either order, filled by its triangles and outlined inside its edges, its points changed in
	place; shapes next to each other and imageless sprites one draw, and a shape between sprites of an image three; a shape outside the
	view not written; `computeBounds` of each; and the shapes disposed with the scene. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class Shapes2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	// The background the scenes are cleared to, and the shapes' color.
	static inline final BACKGROUND = 0xff202020;
	static inline final RED = 0xffff0000;

	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	// The frame's pixel covering a place in design pixels, at the pixel ratio of 2 and a visible area from 0, 0: its centre within a quarter
	// of a design pixel of the place.
	static function at(x:Float, y:Float):Int
		return RendererTests.graphics.pixelAt(Math.floor(x * 2), Math.floor(y * 2));

	static function quads():Array<{floats:Array<Float>, color:Array<Int>, draw:Int}>
		return SceneLayer2dTests.quads();

	static function draws():Int
		return RendererTests.graphics.draws.length;

	// The scene started with the shapes its enter adds.
	static function started(build:Scene2d->Void):Scene2d {
		var scene = new Scene2d();
		scene.onEnter = build;
		SceneLayer2dTests.start(scene);
		return scene;
	}

	// Whether every place is drawn in a color.
	static function all(places:Array<Array<Float>>, color:Int):Bool {
		for (p in places)
			if (at(p[0], p[1]) != color)
				return false;
		return true;
	}

	// A box's four sides, as a string to compare.
	static function sides(box:Aabb2d):String
		return box == null ? "null" : [box.minX, box.minY, box.maxX, box.maxY].map(v -> Math.round(v * 1000) / 1000).join(",");

	static function points(values:Array<Float>):Array<Vector2>
		return [for (i in 0...values.length >> 1) new Vector2(values[i * 2], values[i * 2 + 1])];

	static function rectangles():Void {
		var parent:Node2d = null, rectangle:Rectangle2d = null;
		started(s -> {
			parent = s.world.root.add(new Node2d());
			rectangle = parent.add(new Rectangle2d(20, 10, RED));
			rectangle.transform.position.set(50, 40);
		});
		drawn();
		check(quads().length == 1 && SceneLayer2dTests.cornersAre(quads()[0].floats, 40, 35, 60, 45),
			'a rectangle is one quad about its middle, its anchor by default (${quads()[0].floats})');
		check(all([[40.2, 35.2], [59.6, 44.6], [50, 40]], RED) && all([[39.6, 40], [60.2, 40], [50, 45.2], [50, 34.6]], BACKGROUND),
			"and fills its pixels alone");
		check(rectangle.width == 20 && rectangle.height == 10 && rectangle.color == RED && rectangle.outlineWidth == 0, "its members as constructed");
		var box = rectangle.computeBounds();
		check(sides(box) == "40,35,60,45", 'its bounds are its rectangle (${sides(box)})');
		rectangle.anchorX = rectangle.anchorY = 0;
		drawn();
		check(SceneLayer2dTests.cornersAre(quads()[0].floats, 50, 40, 70, 50), "anchored at its top left, it is drawn from its position");
		rectangle.anchorX = 3;
		check(rectangle.anchorX == 1, "the anchor is clamped to 0 to 1");
		rectangle.anchorX = rectangle.anchorY = .5;
		rectangle.outlineWidth = 2;
		drawn();
		check(quads().length == 4, 'an outline is four quads (${quads().length})');
		check(all([[40.2, 40], [41.6, 40], [59.6, 40], [50, 35.2], [50, 44.6]], RED)
			&& all([[42.4, 40], [50, 40], [50, 37.2], [39.6, 40]], BACKGROUND),
			"drawn inside the rectangle's edges, 2 wide, the middle empty");
		check(sides(rectangle.computeBounds()) == "40,35,60,45", "an outline's bounds are the rectangle's");
		rectangle.outlineWidth = 5;
		drawn();
		check(quads().length == 1 && at(50, 40) == RED, "an outline as wide as half the shorter side fills it");
		rectangle.outlineWidth = -1;
		check(rectangle.outlineWidth == 0, "a negative outline width is clamped to 0, filled");
		rectangle.color = 0x80ff0000;
		parent.opacity = .5;
		drawn();
		check(quads()[0].color.join(",") == "255,0,0,64", 'its color\'s alpha is multiplied by the opacity down the tree (${quads()[0].color})');
		parent.opacity = 1;
		rectangle.color = RED;
		parent.transform.rotation = Math.PI / 4;
		rectangle.transform.position.set(0, 0);
		parent.transform.position.set(50, 40);
		drawn();
		var d = 15 * Math.sqrt(.5);
		check(at(50, 40) == RED && at(50 + 10, 40) == BACKGROUND && at(53.5, 49.2) == RED, "turned an eighth, it is drawn turned");
		check(sides(rectangle.computeBounds()) == [50 - d, 40 - d, 50 + d, 40 + d].map(v -> Math.round(v * 1000) / 1000).join(","),
			'and its bounds contain its turned corners (${sides(rectangle.computeBounds())})');
		rectangle.width = -3;
		drawn();
		check(rectangle.width == 0 && quads().length == 0 && rectangle.computeBounds() == null, "a width below 0 is clamped to 0, not drawn or bounded");
	}

	static function circles():Void {
		var circle:Circle2d = null;
		var scene = started(s -> {
			circle = s.world.root.add(new Circle2d(10, RED));
			circle.transform.position.set(50, 40);
		});
		drawn();
		var segments = Circle2d.segmentsFor(10);
		check(segments == 16
			&& Circle2d.segmentsFor(100) == 46
			&& Circle2d.segmentsFor(.5) == 16
			&& Circle2d.segmentsFor(100000) == 256,
			'a circle\'s segments follow its radius as drawn, 16 to 256 (${segments}, ${Circle2d.segmentsFor(100)})');
		check(quads().length == segments / 2, 'a filled circle is a quad for two of its segments (${quads().length})');
		check(all([[50, 40], [58.6, 40], [41.2, 40], [50, 31.2], [56, 46]], RED)
			&& all([[60.6, 40], [39, 40], [50, 50.6], [58, 48]], BACKGROUND),
			"its pixels within its radius are drawn");
		check(sides(circle.computeBounds()) == "40,30,60,50", 'its bounds are its square (${sides(circle.computeBounds())})');
		scene.world.camera.zoom = 4;
		drawn();
		check(quads().length == Circle2d.segmentsFor(40) / 2
			&& quads().length > segments / 2, "zoomed in, it is drawn with more segments");
		scene.world.camera.zoom = 1;
		circle.outlineWidth = 3;
		drawn();
		check(quads().length == segments, 'an outline is a quad a segment (${quads().length})');
		check(all([[58.6, 40], [41.2, 40], [50, 31.2]], RED)
			&& all([[50, 40], [55.6, 40], [60.6, 40]], BACKGROUND), "drawn inside its radius, 3 wide");
		check(sides(circle.computeBounds()) == "40,30,60,50", "an outline's bounds are the circle's");
		circle.outlineWidth = 10;
		drawn();
		check(quads().length == segments / 2 && at(50, 40) == RED, "an outline as wide as the radius fills it");
		circle.outlineWidth = 0;
		circle.transform.scale.set(2, 1);
		drawn();
		check(all([[50 + 18, 40], [50, 40 + 9]], RED)
			&& all([[50, 40 + 10.6], [50 + 20.6, 40]], BACKGROUND), "scaled 2 across, it is an ellipse");
		check(sides(circle.computeBounds()) == "30,30,70,50", 'and its bounds are the ellipse\'s (${sides(circle.computeBounds())})');
		circle.radius = -1;
		drawn();
		check(circle.radius == 0 && quads().length == 0 && circle.computeBounds() == null, "a radius below 0 is clamped to 0, not drawn or bounded");
	}

	static function lines():Void {
		var line:Line2d = null;
		started(s -> {
			line = s.world.root.add(new Line2d(points([10, 20, 50, 20])));
			line.width = 4;
			line.color = RED;
		});
		drawn();
		check(quads().length == 1, "a line of two points is one quad");
		check(all([[30, 18.2], [30, 21.6], [10.2, 20], [49.6, 20]], RED)
			&& all([[30, 22.2], [30, 17.4], [9.6, 20], [50.2, 20]], BACKGROUND),
			"its width across its points, its ends cut square at them");
		check(sides(line.computeBounds()) == "10,18,50,22", 'its bounds contain its width (${sides(line.computeBounds())})');
		check(new Line2d().width == 1 && new Line2d().color == 0xffffffff && new Line2d().points.length == 0 && !new Line2d().closed,
			"a new line is 1 wide, white, open and without points");
		// A right angle: the joint mitred, its outer corner filled.
		line.points = points([10, 10, 40, 10, 40, 40]);
		drawn();
		check(quads().length == 2 && all([[41.6, 8.6], [40, 10], [41, 25], [25, 11.6]], RED) && all([[42.2, 8], [37.6, 13]], BACKGROUND),
			"a right angle is mitred: two quads, the outer corner filled");
		check(sides(line.computeBounds()) == "10,8,42,40", 'its bounds contain the miter (${sides(line.computeBounds())})');
		// A sharp angle: bevelled, a triangle closing the outer side.
		line.points = points([10, 30, 60, 30, 10, 36]);
		drawn();
		check(quads().length == 3, 'a sharp angle is bevelled: two quads and a triangle (${quads().length})');
		var box = line.computeBounds();
		check(box.maxX < 62.1 && box.maxX > 60, 'and doesn\'t reach far past its point (${sides(box)})');
		// Closed: its last point joined to its first.
		line.points = points([10, 10, 40, 10, 40, 40, 10, 40]);
		drawn();
		check(quads().length == 3 && at(10, 25) == BACKGROUND, "an open line of four points is three quads");
		line.closed = true;
		drawn();
		check(quads().length == 4 && all([[10, 25], [8.2, 8.2], [41.6, 41.6]], RED), "closed, it is four, its every corner mitred");
		// Translucent: a joint's pixels are blended once.
		line.closed = false;
		line.color = 0x80ff0000;
		drawn();
		check(at(40, 10) == at(25, 10) && at(40, 10) != BACKGROUND, 'a translucent line\'s joint is blended once (${StringTools.hex(at(40, 10))})');
		// Moved and added in place.
		line.color = RED;
		line.points = points([10, 10, 40, 10, 40, 40]);
		line.points[2].set(70, 10);
		drawn();
		check(at(60, 10) == RED && at(40, 30) == BACKGROUND, "a point moved in place is drawn moved");
		line.points.push(new Vector2(70, 40));
		drawn();
		check(quads().length == 3 && at(70, 30) == RED, "a point added in place is drawn");
		// Repeated points, too few, and null points.
		line.points = points([10, 10, 10, 10, 40, 10, 40, 10]);
		drawn();
		check(quads().length == 1 && at(25, 10) == RED, "a point repeated is skipped");
		line.points = points([10, 10]);
		drawn();
		check(quads().length == 0 && line.computeBounds() == null, "a line of one point isn't drawn or bounded");
		line.points = null;
		check(line.points != null && line.points.length == 0, "null points are an empty array");
		line.points = points([10, 10, 40, 10]);
		line.width = -2;
		drawn();
		check(line.width == 0 && quads().length == 0, "a width below 0 is clamped to 0, not drawn");
	}

	static function polygons():Void {
		var polygon:Polygon2d = null;
		started(s -> {
			polygon = s.world.root.add(new Polygon2d(points([20, 10, 40, 10, 30, 30])));
			polygon.color = RED;
		});
		drawn();
		check(quads().length == 1 && at(30, 15) == RED && at(21, 25) == BACKGROUND, "a triangle is one quad");
		check(new Polygon2d().points.length == 0 && new Polygon2d().color == 0xffffffff && new Polygon2d().outlineWidth == 0,
			"a new polygon is white and filled, without points");
		var notch:Array<Float> = [10, 10, 50, 10, 50, 20, 20, 20, 20, 50, 10, 50];
		for (order in 0...2) {
			var values = notch.copy();
			if (order == 1) {
				var reversed = [];
				var i = values.length - 2;
				while (i >= 0) {
					reversed.push(values[i]);
					reversed.push(values[i + 1]);
					i -= 2;
				}
				values = reversed;
			}
			polygon.points = points(values);
			polygon.outlineWidth = 0;
			drawn();
			var which = order == 0 ? "clockwise" : "counter-clockwise";
			check(quads().length == 4, 'a concave polygon of six points ($which) is four triangles (${quads().length})');
			check(all([[45, 15], [15, 45], [15, 15], [11, 49]], RED) && all([[35, 35], [21, 21], [51, 15]], BACKGROUND),
				'filled, its notch left empty ($which)');
			check(sides(polygon.computeBounds()) == "10,10,50,50", 'its bounds are its points\' (${sides(polygon.computeBounds())})');
			polygon.outlineWidth = 2;
			drawn();
			check(all([[10.2, 30], [11.6, 30], [30, 10.2], [30, 19.2], [19.2, 35], [49.6, 15]], RED)
				&& all([[15, 30], [30, 15], [30, 20.6], [9.6, 30], [35, 35], [20.6, 35]], BACKGROUND),
				'outlined inside its edges, 2 wide ($which)');
			check(sides(polygon.computeBounds()) == "10,10,50,50", "an outline's bounds are the polygon's");
		}
		polygon.outlineWidth = 0;
		polygon.points = points([10, 10, 40, 10, 40, 40, 10, 40]);
		drawn();
		check(at(25, 25) == RED && at(45, 25) == BACKGROUND, "a square is filled");
		polygon.points[1].set(60, 10);
		polygon.points[2].set(60, 40);
		drawn();
		check(at(55, 25) == RED, "a point moved in place is drawn moved, the polygon divided again");
		polygon.points.pop();
		drawn();
		check(quads().length == 1 && at(15, 35) == BACKGROUND && at(55, 35) == RED, "a point removed in place is drawn without it");
		polygon.points = points([10, 10, 40, 10]);
		drawn();
		check(quads().length == 0 && polygon.computeBounds() == null, "a polygon of two points isn't drawn or bounded");
		polygon.points = null;
		check(polygon.points != null && polygon.points.length == 0, "null points are an empty array");
	}

	static function batching():Void {
		var nodes:Array<Node2d> = [];
		started(s -> {
			nodes.push(s.world.root.add(new Rectangle2d(10, 10, RED)));
			nodes.push(s.world.root.add(new Circle2d(5, RED)));
			nodes.push(s.world.root.add(new Line2d(points([0, 0, 10, 0]))));
			nodes.push(s.world.root.add(new Polygon2d(points([0, 0, 10, 0, 5, 5]))));
			var plain = s.world.root.add(new Sprite2d());
			plain.width = plain.height = 4;
			nodes.push(plain);
			for (i in 0...nodes.length)
				nodes[i].transform.position.set(10 + i * 15, 20);
		});
		drawn();
		check(draws() == 1, 'shapes next to each other and an imageless sprite are one draw (${draws()})');
		started(s -> {
			var image = SceneLayer2dTests.filled(2, 2, 0xff0000ff);
			s.world.root.add(new Sprite2d(image)).transform.position.set(10, 20);
			s.world.root.add(new Rectangle2d(10, 10, RED)).transform.position.set(30, 20);
			s.world.root.add(new Sprite2d(image)).transform.position.set(50, 20);
		});
		drawn();
		check(draws() == 3, 'a shape between sprites of one image splits their run: three draws (${draws()})');
		started(s -> {
			s.world.root.add(new Rectangle2d(10, 10, RED)).transform.position.set(10, 20);
			s.world.root.add(new Text2d("a")).transform.position.set(30, 20);
			s.world.root.add(new Circle2d(5, RED)).transform.position.set(50, 20);
		});
		drawn();
		check(draws() == 3, 'a text between shapes splits their run: three draws (${draws()})');
		var low:Rectangle2d = null, high:Rectangle2d = null;
		started(s -> {
			high = s.world.root.add(new Rectangle2d(10, 10, 0xff00ff00));
			low = s.world.root.add(new Rectangle2d(10, 10, RED));
			high.transform.position.set(50, 40);
			low.transform.position.set(50, 40);
		});
		drawn();
		check(at(50, 40) == RED, "a later shape is drawn over an earlier one");
		high.zIndex = 1;
		drawn();
		check(at(50, 40) == 0xff00ff00, "a shape with a larger z index is drawn over it");
	}

	static function culling():Void {
		var shapes:Array<Node2d> = [];
		var scene = started(s -> {
			shapes.push(s.world.root.add(new Rectangle2d(10, 10, RED)));
			shapes.push(s.world.root.add(new Circle2d(5, RED)));
			shapes.push(s.world.root.add(new Line2d(points([0, 0, 10, 0]))));
			shapes.push(s.world.root.add(new Polygon2d(points([0, 0, 10, 0, 5, 5]))));
			shapes.push(s.world.root.add(new Text2d("a")));
			for (shape in shapes)
				shape.transform.position.set(300, 40);
		});
		drawn();
		check(quads().length == 0, "shapes and a text outside the view aren't written");
		for (shape in shapes)
			shape.transform.position.set(96, 40);
		drawn();
		check(quads().length > shapes.length, "reaching into the view they are written whole");
		scene.world.camera.transform.position.x = 300;
		for (shape in shapes)
			shape.transform.position.set(300, 40);
		drawn();
		check(at(50, 40) != BACKGROUND && quads().length > shapes.length, "the view moved, they are written at its middle");
	}

	static function disposal():Void {
		var shapes:Array<Node2d> = [];
		started(s -> {
			shapes.push(s.world.root.add(new Rectangle2d(10, 10)));
			shapes.push(s.world.root.add(new Circle2d(5)));
			shapes.push(s.world.root.add(new Line2d()));
			shapes.push(s.world.root.add(new Polygon2d()));
		});
		SceneLayer2dTests.app.changeScene(new helix.gyre.Scene());
		for (_ in 0...4)
			SceneLayer2dTests.frame();
		check(shapes.filter(s -> s.disposed).length == 4, "the shapes are disposed with the scene");
	}

	static function main():Void {
		rectangles();
		circles();
		lines();
		polygons();
		batching();
		culling();
		disposal();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
