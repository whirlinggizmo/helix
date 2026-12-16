package helix.gyre.renderer;

import helix.math.Matrix3;
import helix.math.Vector2;

/** A 2D layer's strokes along points: a line's (`Line2d`) and a polygon's outline (`Polygon2d`), each segment a quad between two offsets
	from its points along its normal, the near and the far. A point repeated after the one before it is skipped. Where two segments meet,
	their edges are joined at the point where the offset lines cross, the miter, unless the miter reaches more than `MITER_LIMIT` times
	half the stroke's width from the point, which a sharp angle produces: then each segment ends square at the point and a triangle closes
	the outer side, a bevel. An open stroke's ends are square at its first and last points. The quads are written through `Corners2d`, or
	their corners' box computed for `computeBounds`. Linked by the first line or polygon drawn or bounded. */
@:noCompletion
@:allow(helix.gyre)
class Strokes2d {
	// The longest miter, in halves of the stroke's width, as SVG's and the canvas's default miter limit.
	static inline final MITER_LIMIT = 4.;

	// The indices of the points the stroke passes through, a point equal to the one before skipped, and their count.
	static final passed:Array<Int> = [];
	static var passedCount = 0;
	// Each segment's direction, unit long, by its first point's place in passed.
	static final directionsX:Array<Float> = [];
	static final directionsY:Array<Float> = [];
	// Each passed point's offsets: the vector an offset is multiplied by for the segment ending there (inX, inY) and the segment starting
	// there (outX, outY), the miter's or each segment's normal, and whether the joint is bevelled.
	static final inX:Array<Float> = [];
	static final inY:Array<Float> = [];
	static final outX:Array<Float> = [];
	static final outY:Array<Float> = [];
	static final bevelled:Array<Bool> = [];

	// The world matrix the corners are placed through while bounds runs, instead of written as quads, and the box they grow, read by the
	// caller: the box's sides as floats, so drawing a stroke doesn't link the box's type.
	static var world:Null<Matrix3> = null;
	static var minX = 0.;
	static var minY = 0.;
	static var maxX = 0.;
	static var maxY = 0.;

	// A value written into an array at an index, the array grown by one when the index is its length.
	static inline function put(values:Array<Float>, index:Int, value:Float):Void {
		if (index < values.length)
			values[index] = value;
		else
			values.push(value);
	}

	// The points passed through and their joints, read from the points. Returns the segments' count: 0 under two distinct points; a closed stroke
	// of three points or more has a segment from its last point to its first.
	static function prepare(points:Array<Vector2>, closed:Bool):Int {
		passedCount = 0;
		var lastX = 0., lastY = 0.;
		for (i in 0...points.length) {
			var p = points[i];
			if (p == null || (passedCount > 0 && p.x == lastX && p.y == lastY))
				continue;
			if (passedCount < passed.length)
				passed[passedCount] = i;
			else
				passed.push(i);
			passedCount++;
			lastX = p.x;
			lastY = p.y;
		}
		var first = passedCount > 0 ? points[passed[0]] : null;
		if (closed && passedCount > 2 && first.x == lastX && first.y == lastY)
			passedCount--;
		var count = passedCount;
		if (count < 2)
			return 0;
		var looped = closed && count > 2;
		var segments = looped ? count : count - 1;
		for (k in 0...segments) {
			var from = points[passed[k]], to = points[passed[(k + 1) % count]];
			var dx = to.x - from.x, dy = to.y - from.y;
			var length = Math.sqrt(dx * dx + dy * dy);
			put(directionsX, k, dx / length);
			put(directionsY, k, dy / length);
		}
		for (j in 0...count) {
			var hasIn = looped || j > 0, hasOut = looped || j < count - 1;
			var before = (j + segments - 1) % segments, after = j % segments;
			// A segment's normal is its direction turned a quarter: (-y, x).
			var inNormalX = hasIn ? -directionsY[before] : -directionsY[after],
				inNormalY = hasIn ? directionsX[before] : directionsX[after];
			var outNormalX = hasOut ? -directionsY[after] : inNormalX,
				outNormalY = hasOut ? directionsX[after] : inNormalY;
			var bevel = false;
			if (hasIn && hasOut) {
				// The miter's vector: the normals' sum, scaled by 1 / cos(half the angle between them), which is 2 / |sum|.
				var sumX = inNormalX + outNormalX,
					sumY = inNormalY + outNormalY;
				var squared = sumX * sumX + sumY * sumY;
				if (squared * MITER_LIMIT * MITER_LIMIT >= 4) {
					inNormalX = outNormalX = sumX * 2 / squared;
					inNormalY = outNormalY = sumY * 2 / squared;
				} else
					bevel = true;
			}
			put(inX, j, inNormalX);
			put(inY, j, inNormalY);
			put(outX, j, outNormalX);
			put(outY, j, outNormalY);
			if (j < bevelled.length)
				bevelled[j] = bevel;
			else
				bevelled.push(bevel);
		}
		return segments;
	}

	// The stroke's quads written through Corners2d's placing, between the offsets near and far along each segment's normal, in a color
	// at an opacity.
	static function draw(quads:QuadBatch, points:Array<Vector2>, closed:Bool, near:Float, far:Float, color:Int, opacity:Float):Void {
		var segments = prepare(points, closed);
		if (segments == 0 || near == far)
			return;
		emit(quads, points, segments, near, far, color, opacity);
	}

	// The box of the stroke's corners through a world matrix, into minX, minY, maxX and maxY. Returns whether the stroke has any.
	static function bounds(points:Array<Vector2>, closed:Bool, near:Float, far:Float, world:Matrix3):Bool {
		var segments = prepare(points, closed);
		if (segments == 0 || near == far)
			return false;
		Strokes2d.world = world;
		minX = minY = Math.POSITIVE_INFINITY;
		maxX = maxY = Math.NEGATIVE_INFINITY;
		emit(null, points, segments, near, far, 0, 0);
		Strokes2d.world = null;
		return true;
	}

	// Whether a place is within the stroke's quads, each a segment's from its first point's outgoing offsets to its last point's incoming
	// ones, or a bevel's triangle, as emit writes them. Linked by `SceneLayer2d.pick` alone, so the corners are computed here again rather than
	// through emit.
	static function contains(points:Array<Vector2>, closed:Bool, near:Float, far:Float, x:Float, y:Float):Bool {
		var segments = prepare(points, closed);
		if (segments == 0 || near == far)
			return false;
		var count = passedCount;
		for (k in 0...segments) {
			var from = points[passed[k]], to = points[passed[(k + 1) % count]];
			var sx = outX[k], sy = outY[k], ex = inX[(k + 1) % count], ey = inY[(k + 1) % count];
			var nearStartX = from.x + sx * near,
				nearStartY = from.y + sy * near;
			var farStartX = from.x + sx * far, farStartY = from.y + sy * far;
			var farEndX = to.x + ex * far, farEndY = to.y + ey * far;
			var nearEndX = to.x + ex * near, nearEndY = to.y + ey * near;
			if (Pick2d.inQuad(x, y, nearStartX, nearStartY, farStartX, farStartY, farEndX, farEndY, nearEndX, nearEndY))
				return true;
		}
		var low = near < far ? near : far, high = near < far ? far : near;
		for (j in 0...count) {
			if (!bevelled[j])
				continue;
			var before = (j + segments - 1) % segments, after = j % segments;
			var turn = directionsX[before] * directionsY[after] - directionsY[before] * directionsX[after];
			var outer = turn > 0 ? low : high;
			if (outer == 0)
				continue;
			var p = points[passed[j]];
			if (Pick2d.inTriangle(x, y, p.x, p.y, p.x + inX[j] * outer, p.y + inY[j] * outer, p.x + outX[j] * outer, p.y + outY[j] * outer))
				return true;
		}
		return false;
	}

	// Each segment's quad from its first point's outgoing offsets to its last point's incoming ones, then each bevel's triangle on the
	// joint's outer side: the side the segments turn away from.
	static function emit(quads:Null<QuadBatch>, points:Array<Vector2>, segments:Int, near:Float, far:Float, color:Int, opacity:Float):Void {
		var count = passedCount;
		for (k in 0...segments) {
			var end = (k + 1) % count;
			var from = points[passed[k]], to = points[passed[end]];
			var sx = outX[k], sy = outY[k], ex = inX[end], ey = inY[end];
			corners(quads, from.x
				+ sx * near, from.y
				+ sy * near, from.x
				+ sx * far, from.y
				+ sy * far, to.x
				+ ex * far, to.y
				+ ey * far, to.x
				+ ex * near,
				to.y
				+ ey * near, color, opacity);
		}
		var low = near < far ? near : far, high = near < far ? far : near;
		for (j in 0...count) {
			if (!bevelled[j])
				continue;
			var before = (j + segments - 1) % segments, after = j % segments;
			var turn = directionsX[before] * directionsY[after] - directionsY[before] * directionsX[after];
			var outer = turn > 0 ? low : high;
			if (outer == 0)
				continue;
			var p = points[passed[j]];
			var ax = p.x + inX[j] * outer,
				ay = p.y + inY[j] * outer,
				bx = p.x + outX[j] * outer,
				by = p.y + outY[j] * outer;
			corners(quads, p.x, p.y, ax, ay, bx, by, bx, by, color, opacity);
		}
	}

	// A quad's corners written as a quad, or added to the box through the world matrix.
	static function corners(quads:Null<QuadBatch>, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float, dy:Float, color:Int,
			opacity:Float):Void {
		if (quads != null) {
			Corners2d.fill(quads, ax, ay, bx, by, cx, cy, dx, dy, color, opacity);
			return;
		}
		var m = world;
		grow(m.a * ax + m.c * ay + m.tx, m.b * ax + m.d * ay + m.ty);
		grow(m.a * bx + m.c * by + m.tx, m.b * bx + m.d * by + m.ty);
		grow(m.a * cx + m.c * cy + m.tx, m.b * cx + m.d * cy + m.ty);
		grow(m.a * dx + m.c * dy + m.tx, m.b * dx + m.d * dy + m.ty);
	}

	static inline function grow(x:Float, y:Float):Void {
		if (x < minX)
			minX = x;
		if (x > maxX)
			maxX = x;
		if (y < minY)
			minY = y;
		if (y > maxY)
			maxY = y;
	}
}
