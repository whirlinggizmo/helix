package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Corners2d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Strokes2d;
import helix.math.Matrix3;
import helix.math.Vector2;

/** Represents a polygon of a color in a 2D layer, filled or outlined: a hill, a ship's hull, a room's floor.

	The points are in local units, placed by the node's world transform, in either order around the polygon, and the polygon may be
	concave. It is filled by triangles, divided again only after its points change. Its edges are expected not to cross, and a polygon
	whose edges cross is filled with gaps or overlaps. With `outlineWidth` above 0, only its outline is drawn, inside its edges, its
	corners joined as a closed `Line2d`'s are. Shapes next to each other in the draw order, and the sprites without an image among them,
	are drawn in one draw, and a polygon outside the camera's view isn't drawn.

	```haxe
	var hill = world.root.add(new Polygon2d([new Vector2(0, 100), new Vector2(60, 20), new Vector2(140, 60), new Vector2(200, 100)]));
	hill.color = 0xff2a9d8f;
	``` */
class Polygon2d extends Node2d {
	/** Creates a polygon.

		@param points  Optional. The points, in local units. The polygon retains the array, and an empty one is created when omitted. */
	public function new(?points:Array<Vector2>) {
		super();
		drawsQuad = true;
		if (points != null)
			this.points = points;
	}

	/** Gets or sets the points around the polygon, in local units, in either order. Null is replaced by an empty array.

		The array is read at each frame: a point moved in place (`polygon.points[0].set(x, y)`), added (`push`) or removed is drawn at its
		new place from the next frame, without allocating once the polygon's triangles have room for its points. A point equal to the one before it is
		skipped, and a polygon of fewer than three distinct points isn't drawn. */
	public var points(default, set):Array<Vector2> = [];

	/** Gets or sets the color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the width of the outline, in the layer's units, drawn inside the polygon's edges. 0 by default, which fills the
		polygon. A negative value is clamped to 0. */
	public var outlineWidth(default, set):Float = 0;

	// The points as last divided, x then y, a point equal to the one before skipped, and the last equal to the first; their count.
	final shape:Array<Float> = [];
	var shapeCount = -1;
	// The triangles the polygon was divided into, three indices into shape's points each, and their count.
	final triangles:Array<Int> = [];
	var triangleCount = 0;
	// The shape's signed area, positive when its points turn clockwise on the screen, and its box.
	var area = 0.;
	var minX = 0.;
	var minY = 0.;
	var maxX = 0.;
	var maxY = 0.;

	// The points before and after each point still to divide, shared by every polygon.
	static final before:Array<Int> = [];
	static final after:Array<Int> = [];

	function set_points(value:Array<Vector2>):Array<Vector2>
		return points = value != null ? value : [];

	function set_outlineWidth(value:Float):Float
		return outlineWidth = value > 0 ? value : 0;

	// The shape read from the points again, and divided again, when the points differ from the shape divided last. Returns the shape's
	// point count.
	function divide():Int {
		var count = 0, same = true, lastX = 0., lastY = 0.;
		for (p in points) {
			if (p == null || (count > 0 && p.x == lastX && p.y == lastY))
				continue;
			var at = count * 2;
			if (same && (at + 1 >= shape.length || count >= shapeCount || shape[at] != p.x || shape[at + 1] != p.y))
				same = false;
			if (at < shape.length)
				shape[at] = p.x;
			else
				shape.push(p.x);
			if (at + 1 < shape.length)
				shape[at + 1] = p.y;
			else
				shape.push(p.y);
			count++;
			lastX = p.x;
			lastY = p.y;
		}
		if (count > 2 && shape[0] == lastX && shape[1] == lastY)
			count--;
		if (same && count == shapeCount)
			return count;
		shapeCount = count;
		triangulate(count);
		return count;
	}

	// The shape's area, box and triangles: ears clipped in turn, each a corner turning the polygon's way whose triangle doesn't contain
	// another of the points left. Without an ear, as a polygon whose edges cross can be, the next corner is clipped anyway.
	function triangulate(count:Int):Void {
		triangleCount = 0;
		area = 0;
		if (count < 3)
			return;
		minX = maxX = shape[0];
		minY = maxY = shape[1];
		for (i in 0...count) {
			var x = shape[i * 2], y = shape[i * 2 + 1];
			var j = (i + 1) % count;
			area += x * shape[j * 2 + 1] - shape[j * 2] * y;
			if (x < minX)
				minX = x;
			if (x > maxX)
				maxX = x;
			if (y < minY)
				minY = y;
			if (y > maxY)
				maxY = y;
		}
		area /= 2;
		if (area == 0)
			return;
		for (i in 0...count) {
			var previous = (i + count - 1) % count, next = (i + 1) % count;
			if (i < before.length) {
				before[i] = previous;
				after[i] = next;
			} else {
				before.push(previous);
				after.push(next);
			}
		}
		var left = count, corner = 0, tried = 0;
		while (left > 3) {
			var previous = before[corner], next = after[corner];
			if (isEar(previous, corner, next, left) || tried >= left) {
				addTriangle(previous, corner, next);
				after[previous] = next;
				before[next] = previous;
				left--;
				tried = 0;
			} else
				tried++;
			corner = next;
		}
		addTriangle(before[corner], corner, after[corner]);
	}

	// Whether a corner turns the polygon's way and its triangle doesn't contain another point left.
	function isEar(previous:Int, corner:Int, next:Int, left:Int):Bool {
		var ax = shape[previous * 2], ay = shape[previous * 2 + 1];
		var bx = shape[corner * 2], by = shape[corner * 2 + 1];
		var cx = shape[next * 2], cy = shape[next * 2 + 1];
		var turn = (bx - ax) * (cy - by) - (by - ay) * (cx - bx);
		if (turn * area <= 0)
			return false;
		var other = after[next];
		while (other != previous) {
			var px = shape[other * 2], py = shape[other * 2 + 1];
			if (!((px == ax && py == ay) || (px == bx && py == by) || (px == cx && py == cy))) {
				var first = (bx - ax) * (py - ay) - (by - ay) * (px - ax);
				var second = (cx - bx) * (py - by) - (cy - by) * (px - bx);
				var third = (ax - cx) * (py - cy) - (ay - cy) * (px - cx);
				if (area > 0 ? (first >= 0 && second >= 0 && third >= 0) : (first <= 0 && second <= 0 && third <= 0))
					return false;
			}
			other = after[other];
		}
		return true;
	}

	function addTriangle(a:Int, b:Int, c:Int):Void {
		var at = triangleCount * 3;
		for (k in 0...3) {
			var index = k == 0 ? a : k == 1 ? b : c;
			if (at + k < triangles.length)
				triangles[at + k] = index;
			else
				triangles.push(index);
		}
		triangleCount++;
	}

	// The outline's offsets from the edges: inside, toward the side the normals point when the points turn clockwise on the screen.
	inline function near():Float
		return area > 0 ? 0 : -outlineWidth;

	inline function far():Float
		return area > 0 ? outlineWidth : 0;

	// The polygon's triangles, or its outline's quads, through the node's drawn world and the camera's view, when its box reaches into
	// the view.
	override function drawQuads(renderer:Renderer):Void {
		if (divide() < 3 || area == 0)
			return;
		var reach = outlineWidth * Strokes2d.MITER_LIMIT;
		Corners2d.place(drawnWorld);
		if (!Corners2d.reaches(minX - reach, minY - reach, maxX + reach, maxY + reach))
			return;
		var quads = renderer.useQuads();
		if (outlineWidth > 0) {
			Strokes2d.draw(quads, points, true, near(), far(), color, drawnOpacity);
			return;
		}
		for (t in 0...triangleCount) {
			var a = triangles[t * 3] * 2,
				b = triangles[t * 3 + 1] * 2,
				c = triangles[t * 3 + 2] * 2;
			Corners2d.triangle(quads, shape[a], shape[a + 1], shape[b], shape[b + 1], shape[c], shape[c + 1], color, drawnOpacity);
		}
	}

	// Whether a place in local units is within the polygon's triangles, or within its outline's quads when it is outlined.
	override function hits(x:Float, y:Float):Bool {
		if (divide() < 3 || area == 0)
			return false;
		if (outlineWidth > 0)
			return Strokes2d.contains(points, true, near(), far(), x, y);
		if (x < minX || x > maxX || y < minY || y > maxY)
			return false;
		for (t in 0...triangleCount) {
			var a = triangles[t * 3] * 2,
				b = triangles[t * 3 + 1] * 2,
				c = triangles[t * 3 + 2] * 2;
			if (helix.gyre.renderer.Pick2d.inTriangle(x, y, shape[a], shape[a + 1], shape[b], shape[b + 1], shape[c], shape[c + 1]))
				return true;
		}
		return false;
	}

	// The polygon's points through the node's world matrix, and its outline's quads' corners, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var count = divide();
		if (count < 3 || area == 0)
			return drawn;
		for (i in 0...count) {
			var x = shape[i * 2], y = shape[i * 2 + 1];
			box.expand(world.a * x + world.c * y + world.tx, world.b * x + world.d * y + world.ty);
		}
		if (outlineWidth > 0 && Strokes2d.bounds(points, true, near(), far(), world))
			box.expand(Strokes2d.minX, Strokes2d.minY).expand(Strokes2d.maxX, Strokes2d.maxY);
		return true;
	}
}
