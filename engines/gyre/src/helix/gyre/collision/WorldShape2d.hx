package helix.gyre.collision;

/** A solid or a trigger in a layer's units, a circle or a rectangle turned and scaled (a parallelogram), and the tests of a moving box or
	circle against it. The box or circle is tested as its middle, against this shape widened by it: a box's half width and height (`hx`,
	`hy`), or a circle's radius (`r`), the others 0; all 0 is a point, as a ray's.

	A test's result is written into statics (`hitAt`, `normalX`, `normalY`), so a test doesn't allocate. */
@:noCompletion
@:allow(helix.gyre)
class WorldShape2d {
	// The faces of a tile that a whole solid tile adjoins, whose normals a body isn't pushed out along (innerFaces).
	static inline final LEFT = 1;
	static inline final RIGHT = 2;
	static inline final UP = 4;
	static inline final DOWN = 8;

	// When a sweep meets the shape, in lengths of the move, and the surface's normal there; and the normal of the last separation.
	static var hitAt = 0.;
	static var normalX = 0.;
	static var normalY = 0.;

	// How far a sweep may start inside the surface it moves into and still meet it, at 0.
	static var tolerance = 0.;

	// Whether the shape has an area, and all its numbers are finite. One that doesn't isn't tested.
	var valid = false;
	// The middle.
	var x = 0.;
	var y = 0.;
	// A circle's radius, or 0 for a rectangle.
	var radius = 0.;
	// A rectangle's half width and half height, turned and scaled.
	var ux = 0.;
	var uy = 0.;
	var vx = 0.;
	var vy = 0.;
	// The normals of the rectangle's sides along its width (toward v) and along its height (toward u), and the sides' distances from the
	// middle.
	var n1x = 0.;
	var n1y = 0.;
	var e1 = 0.;
	var n2x = 0.;
	var n2y = 0.;
	var e2 = 0.;
	// Half the size of the upright box around the shape.
	var ax = 0.;
	var ay = 0.;
	// Whether the rectangle's sides lie along the axes.
	var upright = true;
	// Whether only a surface facing up stops a body.
	var oneWay = false;
	// The collider the shape is, or null for a tile's.
	var owner:Null<Collider2d> = null;
	// A tile's layer, column and row, and its faces that whole solid tiles adjoin.
	var tileLayer:Null<TileLayer2d> = null;
	var column = 0;
	var row = 0;
	var innerFaces = 0;
	// Whether a body couldn't be moved out of it this step.
	var stuck = false;

	function new() {}

	// Placed as a circle.
	function placeCircle(x:Float, y:Float, radius:Float):Void {
		this.x = x;
		this.y = y;
		this.radius = radius;
		ux = uy = vx = vy = 0;
		ax = ay = radius;
		upright = true;
		valid = radius > 0 && finite(x) && finite(y) && finite(radius);
	}

	// Placed as a rectangle of half axes u and v.
	function placeRectangle(x:Float, y:Float, ux:Float, uy:Float, vx:Float, vy:Float):Void {
		this.x = x;
		this.y = y;
		radius = 0;
		this.ux = ux;
		this.uy = uy;
		this.vx = vx;
		this.vy = vy;
		ax = Math.abs(ux) + Math.abs(vx);
		ay = Math.abs(uy) + Math.abs(vy);
		upright = (uy == 0 && vx == 0) || (ux == 0 && vy == 0);
		var u = Math.sqrt(ux * ux + uy * uy),
			v = Math.sqrt(vx * vx + vy * vy),
			area = Math.abs(ux * vy - uy * vx);
		valid = area > 0 && finite(x) && finite(y) && finite(ax) && finite(ay) && finite(area);
		if (!valid)
			return;
		n1x = -uy / u;
		n1y = ux / u;
		if (n1x * vx + n1y * vy < 0) {
			n1x = -n1x;
			n1y = -n1y;
		}
		e1 = n1x * vx + n1y * vy;
		n2x = -vy / v;
		n2y = vx / v;
		if (n2x * ux + n2y * uy < 0) {
			n2x = -n2x;
			n2y = -n2y;
		}
		e2 = n2x * ux + n2y * uy;
	}

	static inline function finite(value:Float):Bool
		return value - value == 0;

	// Moves a placed shape's middle.
	function moveTo(x:Float, y:Float):Void {
		this.x = x;
		this.y = y;
	}

	// Whether a body's middle moving from px, py by dx, dy meets the shape, from outside it: writes hitAt, which may be past 1, and the
	// normal.
	function sweep(px:Float, py:Float, hx:Float, hy:Float, r:Float, dx:Float, dy:Float):Bool {
		var qx = px - x, qy = py - y;
		if (radius > 0) {
			if (hx == 0 && hy == 0)
				return sweepCircle(qx, qy, radius + r, dx, dy);
			return sweepRounded(qx, qy, hx, 0, 0, hy, 0, 1, hy, 1, 0, hx, radius, dx, dy);
		}
		if (r > 0)
			return sweepRounded(qx, qy, ux, uy, vx, vy, n1x, n1y, e1, n2x, n2y, e2, r, dx, dy);
		// The widened rectangle is what lies between its pairs of sides: the axes' first, the vertical's before the horizontal's, so a
		// move that meets a corner exactly meets the floor.
		enterAt = Math.NEGATIVE_INFINITY;
		leaveAt = Math.POSITIVE_INFINITY;
		if (!slab(qy, dy, ay + hy, 0, 1) || !slab(qx, dx, ax + hx, 1, 0))
			return false;
		if (!upright
			&& (!slab(qx * n1x + qy * n1y, dx * n1x + dy * n1y, e1 + hx * Math.abs(n1x) + hy * Math.abs(n1y), n1x, n1y)
				|| !slab(qx * n2x + qy * n2y, dx * n2x + dy * n2y, e2 + hx * Math.abs(n2x) + hy * Math.abs(n2y), n2x, n2y)))
			return false;
		if (!(enterAt < leaveAt))
			return false;
		hitAt = enterAt;
		if (hitAt < 0) {
			if (hitAt * (dx * normalX + dy * normalY) > tolerance)
				return false;
			hitAt = 0;
		}
		return true;
	}

	// When a sweep has entered between every pair of sides so far, and when it leaves between one.
	static var enterAt = 0.;
	static var leaveAt = 0.;

	// A pair of sides, at half on either side of the middle along a normal: s and m are the place and the move along it. False when the
	// move is never between them.
	static inline function slab(s:Float, m:Float, half:Float, nx:Float, ny:Float):Bool {
		var meets = true;
		if (m > 0) {
			var at = (-half - s) / m;
			if (at > enterAt) {
				enterAt = at;
				normalX = -nx;
				normalY = -ny;
			}
			at = (half - s) / m;
			if (at < leaveAt)
				leaveAt = at;
		} else if (m < 0) {
			var at = (half - s) / m;
			if (at > enterAt) {
				enterAt = at;
				normalX = nx;
				normalY = ny;
			}
			at = (-half - s) / m;
			if (at < leaveAt)
				leaveAt = at;
		} else
			meets = s > -half && s < half;
		return meets;
	}

	// A point's move against a circle around the origin.
	static function sweepCircle(qx:Float, qy:Float, radius:Float, dx:Float, dy:Float):Bool {
		var b = qx * dx + qy * dy;
		if (!(b < 0))
			return false;
		var distance = Math.sqrt(qx * qx + qy * qy);
		if (distance <= radius) {
			if (distance <= radius - tolerance || tolerance == 0)
				return false;
			hitAt = 0;
			normalX = qx / distance;
			normalY = qy / distance;
			return true;
		}
		return corner(qx, qy, radius, dx, dy, Math.POSITIVE_INFINITY);
	}

	// A point's move against a circle around a place it is qx, qy from, met before a time: writes the hit.
	static function corner(qx:Float, qy:Float, radius:Float, dx:Float, dy:Float, before:Float):Bool {
		var a = dx * dx + dy * dy, b = qx * dx + qy * dy;
		if (!(b < 0))
			return false;
		var under = b * b - a * (qx * qx + qy * qy - radius * radius);
		if (!(under >= 0))
			return false;
		var at = (-b - Math.sqrt(under)) / a;
		if (!(at >= 0 && at < before))
			return false;
		hitAt = at;
		normalX = (qx + dx * at) / radius;
		normalY = (qy + dy * at) / radius;
		return true;
	}

	// A point's move against a rectangle of half axes u and v widened by a radius, its corners round.
	static function sweepRounded(qx:Float, qy:Float, ux:Float, uy:Float, vx:Float, vy:Float, n1x:Float, n1y:Float, e1:Float, n2x:Float, n2y:Float, e2:Float,
			radius:Float, dx:Float, dy:Float):Bool {
		var apart = roundedSeparation(qx, qy, ux, uy, vx, vy, n1x, n1y, e1, n2x, n2y, e2, radius);
		if (apart <= 0) {
			hitAt = 0;
			return apart > -tolerance && dx * normalX + dy * normalY < 0;
		}
		hitAt = Math.POSITIVE_INFINITY;
		side(qx, qy, ux, uy, vx, vy, n1x, n1y, e1 + radius, radius, dx, dy);
		side(qx, qy, ux, uy, -vx, -vy, -n1x, -n1y, e1 + radius, radius, dx, dy);
		side(qx, qy, vx, vy, ux, uy, n2x, n2y, e2 + radius, radius, dx, dy);
		side(qx, qy, vx, vy, -ux, -uy, -n2x, -n2y, e2 + radius, radius, dx, dy);
		corner(qx - ux - vx, qy - uy - vy, radius, dx, dy, hitAt);
		corner(qx - ux + vx, qy - uy + vy, radius, dx, dy, hitAt);
		corner(qx + ux - vx, qy + uy - vy, radius, dx, dy, hitAt);
		corner(qx + ux + vx, qy + uy + vy, radius, dx, dy, hitAt);
		return hitAt < Math.POSITIVE_INFINITY;
	}

	// A point's move against one side of a widened rectangle: the side's middle and half length, its normal, and its distance from the
	// rectangle's middle. A hit sooner than hitAt replaces it.
	static function side(qx:Float, qy:Float, alongX:Float, alongY:Float, middleX:Float, middleY:Float, nx:Float, ny:Float, out:Float, radius:Float, dx:Float,
			dy:Float):Void {
		var m = dx * nx + dy * ny, s = qx * nx + qy * ny - out;
		if (!(m < 0 && s >= 0))
			return;
		var at = -s / m;
		if (at >= hitAt)
			return;
		var along = (qx + dx * at - nx * radius - middleX) * alongX + (qy + dy * at - ny * radius - middleY) * alongY;
		if (Math.abs(along) > alongX * alongX + alongY * alongY)
			return;
		hitAt = at;
		normalX = nx;
		normalY = ny;
	}

	// How far a body is from the shape: below 0, how deep it is inside. Writes the normal, out of the shape the shortest way. Outside a
	// corner it is at most the distance.
	function separation(px:Float, py:Float, hx:Float, hy:Float, r:Float):Float {
		var qx = px - x, qy = py - y;
		if (radius > 0)
			return roundedSeparation(qx, qy, hx, 0, 0, hy, 0, 1, hy, 1, 0, hx, radius + r);
		if (r > 0)
			return roundedSeparation(qx, qy, ux, uy, vx, vy, n1x, n1y, e1, n2x, n2y, e2, r);
		var most = Math.NEGATIVE_INFINITY;
		if (innerFaces == 0) {
			normalX = 0;
			normalY = qy > 0 ? 1 : -1;
			most = Math.abs(qy) - ay - hy;
			var across = Math.abs(qx) - ax - hx;
			if (across > most) {
				most = across;
				normalX = qx > 0 ? 1 : -1;
				normalY = 0;
			}
			if (upright)
				return most;
		}
		var s = qx * n1x + qy * n1y, t = qx * n2x + qy * n2y;
		var apart1 = Math.abs(s) - e1 - hx * Math.abs(n1x) - hy * Math.abs(n1y),
			apart2 = Math.abs(t) - e2 - hx * Math.abs(n2x) - hy * Math.abs(n2y);
		if (innerFaces != 0)
			return outOfTile(s, t, e1 + hx * Math.abs(n1x) + hy * Math.abs(n1y), e2 + hx * Math.abs(n2x) + hy * Math.abs(n2y));
		if (apart1 > most) {
			most = apart1;
			normalX = s > 0 ? n1x : -n1x;
			normalY = s > 0 ? n1y : -n1y;
		}
		if (apart2 > most) {
			most = apart2;
			normalX = t > 0 ? n2x : -n2x;
			normalY = t > 0 ? n2y : -n2y;
		}
		return most;
	}

	// A body's separation from a tile that other whole tiles adjoin, out through the faces that aren't adjoined alone. One adjoined on
	// every side, or not overlapped, is far.
	function outOfTile(s:Float, t:Float, half1:Float, half2:Float):Float {
		if (Math.abs(s) - half1 >= 0 || Math.abs(t) - half2 >= 0)
			return Math.max(Math.abs(s) - half1, Math.abs(t) - half2) + FAR;
		var most = Math.NEGATIVE_INFINITY;
		if (innerFaces & UP == 0 && -s - half1 > most) {
			most = -s - half1;
			normalX = -n1x;
			normalY = -n1y;
		}
		if (innerFaces & LEFT == 0 && -t - half2 > most) {
			most = -t - half2;
			normalX = -n2x;
			normalY = -n2y;
		}
		if (innerFaces & RIGHT == 0 && t - half2 > most) {
			most = t - half2;
			normalX = n2x;
			normalY = n2y;
		}
		if (innerFaces & DOWN == 0 && s - half1 > most) {
			most = s - half1;
			normalX = n1x;
			normalY = n1y;
		}
		return most == Math.NEGATIVE_INFINITY ? BURIED : most;
	}

	// The separation of a tile that isn't overlapped, at least, and of one a body is inside that other tiles adjoin on every side.
	static inline final FAR = 1e6;
	static inline final BURIED = 1e9;

	// A point's separation from a rectangle of half axes u and v around the origin, or the origin itself, widened by a radius.
	static function roundedSeparation(qx:Float, qy:Float, ux:Float, uy:Float, vx:Float, vy:Float, n1x:Float, n1y:Float, e1:Float, n2x:Float, n2y:Float,
			e2:Float, radius:Float):Float {
		var s = qx * n1x + qy * n1y, t = qx * n2x + qy * n2y;
		var apart1 = Math.abs(s) - e1, apart2 = Math.abs(t) - e2;
		if (e1 > 0 && apart1 <= 0 && apart2 <= 0) {
			if (apart1 >= apart2) {
				normalX = s > 0 ? n1x : -n1x;
				normalY = s > 0 ? n1y : -n1y;
				return apart1 - radius;
			}
			normalX = t > 0 ? n2x : -n2x;
			normalY = t > 0 ? n2y : -n2y;
			return apart2 - radius;
		}
		nearest = Math.POSITIVE_INFINITY;
		if (e1 > 0) {
			toward(qx - vx, qy - vy, ux, uy);
			toward(qx + vx, qy + vy, ux, uy);
			toward(qx - ux, qy - uy, vx, vy);
			toward(qx + ux, qy + uy, vx, vy);
		} else
			toward(qx, qy, 0, 0);
		var distance = Math.sqrt(nearest);
		if (distance > 0) {
			normalX = nearestX / distance;
			normalY = nearestY / distance;
		} else {
			normalX = 0;
			normalY = -1;
		}
		return distance - radius;
	}

	// The nearest place of a rectangle's sides found so far: its distance squared, and the way from it.
	static var nearest = 0.;
	static var nearestX = 0.;
	static var nearestY = 0.;

	// The nearest place on a side around a middle that a point is qx, qy from.
	static function toward(qx:Float, qy:Float, alongX:Float, alongY:Float):Void {
		var length = alongX * alongX + alongY * alongY;
		var at = length > 0 ? (qx * alongX + qy * alongY) / length : 0;
		if (at > 1)
			at = 1;
		else if (at < -1)
			at = -1;
		var x = qx - alongX * at, y = qy - alongY * at;
		var squared = x * x + y * y;
		if (squared < nearest) {
			nearest = squared;
			nearestX = x;
			nearestY = y;
		}
	}
}
