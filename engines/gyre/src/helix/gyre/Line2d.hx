package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Corners2d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Strokes2d;
import helix.math.Matrix3;
import helix.math.Vector2;

/** Represents a line of a color through points in a 2D layer: a path, a laser, a rope, a graph.

	The points are in local units, placed by the node's world transform, and the width is in the layer's units, which the node's scale
	multiplies. Each segment is drawn `width` wide about its points, and two segments meet at a sharp corner, the outer edges extended to
	where they cross, unless the corner would reach more than four times half the width from its point: then the corner is cut flat. The
	ends are cut square at the first and the last points. A point equal to the one before it is skipped. Shapes next to each other in
	the draw order, and the sprites without an image among them, are drawn in one draw, and a line outside the camera's view isn't drawn.

	```haxe
	var path = world.root.add(new Line2d([new Vector2(0, 0), new Vector2(100, 40), new Vector2(200, 0)]));
	path.width = 4;
	path.points[1].set(100, 60);
	``` */
class Line2d extends Node2d {
	/** Creates a line.

		@param points  Optional. The points, in local units. The line retains the array, and an empty one is created when omitted. */
	public function new(?points:Array<Vector2>) {
		super();
		drawsQuad = true;
		if (points != null)
			this.points = points;
	}

	/** Gets or sets the points the line passes through, in local units, first to last. Null is replaced by an empty array.

		The array is read at each frame: a point moved in place (`line.points[0].set(x, y)`), added (`push`) or removed is drawn at its new
		place from the next frame, without allocating. A line of fewer than two distinct points isn't drawn. */
	public var points(default, set):Array<Vector2> = [];

	/** Gets or sets the width, in the layer's units. 1 by default. A negative value is clamped to 0, which isn't drawn. */
	public var width(default, set):Float = 1;

	/** Gets or sets the color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets a value indicating whether the line returns from its last point to its first, its every corner joined. False by
		default. A closed line of fewer than three distinct points is drawn open. */
	public var closed:Bool = false;

	function set_points(value:Array<Vector2>):Array<Vector2>
		return points = value != null ? value : [];

	function set_width(value:Float):Float
		return width = value > 0 ? value : 0;

	// The line's quads through the node's drawn world and the camera's view, when its points' box, grown by its longest corner, reaches
	// into the view.
	override function drawQuads(renderer:Renderer):Void {
		var half = width / 2;
		if (half <= 0 || points.length < 2)
			return;
		var minX = Math.POSITIVE_INFINITY,
			minY = Math.POSITIVE_INFINITY,
			maxX = Math.NEGATIVE_INFINITY,
			maxY = Math.NEGATIVE_INFINITY;
		for (p in points)
			if (p != null) {
				if (p.x < minX)
					minX = p.x;
				if (p.x > maxX)
					maxX = p.x;
				if (p.y < minY)
					minY = p.y;
				if (p.y > maxY)
					maxY = p.y;
			}
		var reach = half * Strokes2d.MITER_LIMIT;
		Corners2d.place(drawnWorld);
		if (!Corners2d.reaches(minX - reach, minY - reach, maxX + reach, maxY + reach))
			return;
		Strokes2d.draw(renderer.useQuads(), points, closed, -half, half, color, drawnOpacity);
	}

	// Whether a place in local units is within the line's quads, its segments and its bevels.
	override function hits(x:Float, y:Float):Bool {
		var half = width / 2;
		return half > 0 && points.length >= 2 && Strokes2d.contains(points, closed, -half, half, x, y);
	}

	// The line's quads' corners through the node's world matrix, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var half = width / 2;
		if (half <= 0)
			return drawn;
		if (!Strokes2d.bounds(points, closed, -half, half, world))
			return drawn;
		box.expand(Strokes2d.minX, Strokes2d.minY).expand(Strokes2d.maxX, Strokes2d.maxY);
		return true;
	}
}
