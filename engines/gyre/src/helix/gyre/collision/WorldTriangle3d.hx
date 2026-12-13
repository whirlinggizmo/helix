package helix.gyre.collision;

/** A triangle of a mesh collider in the layer's units, and the tests of a moving body against it, as `WorldShape3d`'s: both its sides
	stop a body.

	The triangle widened by a body's core (its box, or its capsule's segment) is a solid whose faces are along the pairs of its edges'
	directions, as a widened box's are; but a triangle isn't the same on both sides of its middle, so each face's place is read on both
	sides apart. A round body widens it by its radius too: a cylinder along each edge of the widened solid, its ends round. A body's core
	in the triangle's plane, as a capsule's beside a wall, leaves the widened solid flat: its face, and a side along each edge. */
@:noCompletion
@:allow(helix.gyre)
class WorldTriangle3d extends WorldShape3d {
	// The corners, from the middle.
	var x0 = 0.;
	var y0 = 0.;
	var z0 = 0.;
	var x1 = 0.;
	var y1 = 0.;
	var z1 = 0.;
	var x2 = 0.;
	var y2 = 0.;
	var z2 = 0.;
	// The normal, of length 1.
	var fx = 0.;
	var fy = 1.;
	var fz = 0.;

	function new() {
		super();
		kind = WorldShape3d.TRIANGLE;
	}

	// Placed at three corners.
	function placeTriangle(ax0:Float, ay0:Float, az0:Float, ax1:Float, ay1:Float, az1:Float, ax2:Float, ay2:Float, az2:Float):Void {
		x = (ax0 + ax1 + ax2) / 3;
		y = (ay0 + ay1 + ay2) / 3;
		z = (az0 + az1 + az2) / 3;
		x0 = ax0 - x;
		y0 = ay0 - y;
		z0 = az0 - z;
		x1 = ax1 - x;
		y1 = ay1 - y;
		z1 = az1 - z;
		x2 = ax2 - x;
		y2 = ay2 - y;
		z2 = az2 - z;
		ax = Math.max(Math.abs(x0), Math.max(Math.abs(x1), Math.abs(x2)));
		ay = Math.max(Math.abs(y0), Math.max(Math.abs(y1), Math.abs(y2)));
		az = Math.max(Math.abs(z0), Math.max(Math.abs(z1), Math.abs(z2)));
		var ux = x1 - x0, uy = y1 - y0, uz = z1 - z0;
		var vx = x2 - x0, vy = y2 - y0, vz = z2 - z0;
		var cx = uy * vz - uz * vy,
			cy = uz * vx - ux * vz,
			cz = ux * vy - uy * vx;
		var length = Math.sqrt(cx * cx + cy * cy + cz * cz);
		valid = length > 0 && WorldShape3d.finite(length) && WorldShape3d.finite(x) && WorldShape3d.finite(y) && WorldShape3d.finite(z);
		if (valid) {
			fx = cx / length;
			fy = cy / length;
			fz = cz / length;
		}
	}

	// The widened triangle of the last build: each face's normal and its places on either side, their count, the count of them that are
	// faces (a flat one's others are its sides), whether it is flat, and the body's half reach upward.
	static final axisX:Array<Float> = [for (_ in 0...MOST_AXES) 0.];
	static final axisY:Array<Float> = [for (_ in 0...MOST_AXES) 0.];
	static final axisZ:Array<Float> = [for (_ in 0...MOST_AXES) 0.];
	static final lows:Array<Float> = [for (_ in 0...MOST_AXES) 0.];
	static final highs:Array<Float> = [for (_ in 0...MOST_AXES) 0.];
	static var axisCount = 0;
	static var faces = 0;
	static var flat = false;
	static var reachY = 0.;

	static inline final MOST_AXES = 16;
	static inline final ROUNDING = 1e-9;

	// The triangle widened by a body's core and radius.
	function build(hx:Float, hy:Float, hz:Float, hs:Float, r:Float):Void {
		WorldShape3d.widened = r;
		var by = hy + hs;
		reachY = by;
		axisCount = 0;
		addAxis(fx, fy, fz, hx, by, hz);
		flat = !(hx > 0 && Math.abs(fx) > ROUNDING) && !(by > 0 && Math.abs(fy) > ROUNDING) && !(hz > 0 && Math.abs(fz) > ROUNDING);
		if (!flat) {
			for (k in 0...3) {
				var ex = k == 0 ? x1 - x0 : k == 1 ? x2 - x1 : x0 - x2,
					ey = k == 0 ? y1 - y0 : k == 1 ? y2 - y1 : y0 - y2,
					ez = k == 0 ? z1 - z0 : k == 1 ? z2 - z1 : z0 - z2;
				// The edge across each of the body's directions: x, y and z.
				if (hx > 0)
					addAxis(0, ez, -ey, hx, by, hz);
				if (by > 0)
					addAxis(-ez, 0, ex, hx, by, hz);
				if (hz > 0)
					addAxis(ey, -ex, 0, hx, by, hz);
			}
			// The box's own faces.
			if (hy > 0 && hz > 0)
				addAxis(1, 0, 0, hx, by, hz);
			if (hx > 0 && hz > 0)
				addAxis(0, 1, 0, hx, by, hz);
			if (hx > 0 && hy > 0)
				addAxis(0, 0, 1, hx, by, hz);
			faces = axisCount;
			return;
		}
		faces = 1;
		// A flat one's sides: across each edge, and across each of the body's directions, in the plane.
		for (k in 0...3) {
			var ex = k == 0 ? x1 - x0 : k == 1 ? x2 - x1 : x0 - x2,
				ey = k == 0 ? y1 - y0 : k == 1 ? y2 - y1 : y0 - y2,
				ez = k == 0 ? z1 - z0 : k == 1 ? z2 - z1 : z0 - z2;
			addAxis(fy * ez - fz * ey, fz * ex - fx * ez, fx * ey - fy * ex, hx, by, hz);
		}
		if (hx > 0)
			addAxis(0, fz, -fy, hx, by, hz);
		if (by > 0)
			addAxis(-fz, 0, fx, hx, by, hz);
		if (hz > 0)
			addAxis(fy, -fx, 0, hx, by, hz);
	}

	// A face added along a direction: the triangle's corners' least and most along it, widened by the body's core's reach.
	function addAxis(nx:Float, ny:Float, nz:Float, hx:Float, by:Float, hz:Float):Void {
		var length = Math.sqrt(nx * nx + ny * ny + nz * nz);
		if (!(length > 0))
			return;
		nx /= length;
		ny /= length;
		nz /= length;
		var a = x0 * nx + y0 * ny + z0 * nz,
			b = x1 * nx + y1 * ny + z1 * nz,
			c = x2 * nx + y2 * ny + z2 * nz;
		var half = hx * Math.abs(nx) + by * Math.abs(ny) + hz * Math.abs(nz);
		var i = axisCount++;
		axisX[i] = nx;
		axisY[i] = ny;
		axisZ[i] = nz;
		lows[i] = Math.min(a, Math.min(b, c)) - half;
		highs[i] = Math.max(a, Math.max(b, c)) + half;
	}

	override function sweep(px:Float, py:Float, pz:Float, hx:Float, hy:Float, hz:Float, hs:Float, r:Float, dx:Float, dy:Float, dz:Float):Bool {
		var qx = px - x, qy = py - y, qz = pz - z;
		build(hx, hy, hz, hs, r);
		var round = WorldShape3d.widened;
		WorldShape3d.enterAt = Math.NEGATIVE_INFINITY;
		WorldShape3d.leaveAt = Math.POSITIVE_INFINITY;
		for (i in 0...axisCount)
			if (!slab(qx * axisX[i]
				+ qy * axisY[i]
				+ qz * axisZ[i], dx * axisX[i]
				+ dy * axisY[i]
				+ dz * axisZ[i], lows[i]
				- round, highs[i]
				+ round, i))
				return false;
		var enterAt = WorldShape3d.enterAt, leaveAt = WorldShape3d.leaveAt;
		// A flat solid without a radius is met on its plane, where a move enters and leaves it at once.
		if (flat && round == 0 ? !(enterAt <= leaveAt) : !(enterAt < leaveAt))
			return false;
		var side = WorldShape3d.enteredSide, sign = WorldShape3d.enteredSign;
		if (round == 0) {
			WorldShape3d.hitAt = enterAt;
			WorldShape3d.normalX = axisX[side] * sign;
			WorldShape3d.normalY = axisY[side] * sign;
			WorldShape3d.normalZ = axisZ[side] * sign;
			if (enterAt < 0) {
				if (enterAt * (dx * WorldShape3d.normalX + dy * WorldShape3d.normalY + dz * WorldShape3d.normalZ) > WorldShape3d.tolerance)
					return false;
				WorldShape3d.hitAt = 0;
			}
			return true;
		}
		if (enterAt >= 0) {
			// Entered a face widened by the radius: met there when the place under it is on the face.
			var onX = qx + dx * enterAt - axisX[side] * sign * round,
				onY = qy + dy * enterAt - axisY[side] * sign * round,
				onZ = qz + dz * enterAt - axisZ[side] * sign * round;
			if (side < faces && within(onX, onY, onZ, side)) {
				WorldShape3d.hitAt = enterAt;
				WorldShape3d.normalX = axisX[side] * sign;
				WorldShape3d.normalY = axisY[side] * sign;
				WorldShape3d.normalZ = axisZ[side] * sign;
				return true;
			}
			WorldShape3d.hitAt = Math.POSITIVE_INFINITY;
			edges(qx, qy, qz, dx, dy, dz, false);
			return WorldShape3d.hitAt < Math.POSITIVE_INFINITY;
		}
		// From inside the faces widened: met at once from within the tolerance inside, or where it meets an edge.
		var apart = separationOf(qx, qy, qz);
		if (apart <= 0) {
			WorldShape3d.hitAt = 0;
			return apart > -WorldShape3d.tolerance
				&& dx * WorldShape3d.normalX + dy * WorldShape3d.normalY + dz * WorldShape3d.normalZ < 0;
		}
		WorldShape3d.hitAt = Math.POSITIVE_INFINITY;
		edges(qx, qy, qz, dx, dy, dz, false);
		return WorldShape3d.hitAt < Math.POSITIVE_INFINITY;
	}

	// A face's places along its normal, low and high: s and m are the place and the move along it. False when the move is never between
	// them.
	static inline function slab(s:Float, m:Float, low:Float, high:Float, side:Int):Bool {
		var meets = true;
		if (m > 0) {
			var at = (low - s) / m;
			if (at > WorldShape3d.enterAt) {
				WorldShape3d.enterAt = at;
				WorldShape3d.enteredSide = side;
				WorldShape3d.enteredSign = -1;
			}
			at = (high - s) / m;
			if (at < WorldShape3d.leaveAt)
				WorldShape3d.leaveAt = at;
		} else if (m < 0) {
			var at = (high - s) / m;
			if (at > WorldShape3d.enterAt) {
				WorldShape3d.enterAt = at;
				WorldShape3d.enteredSide = side;
				WorldShape3d.enteredSign = 1;
			}
			at = (low - s) / m;
			if (at < WorldShape3d.leaveAt)
				WorldShape3d.leaveAt = at;
		} else
			meets = s > low && s < high;
		return meets;
	}

	// Whether a place is within the faces other than one, by a rounding.
	static function within(qx:Float, qy:Float, qz:Float, except:Int):Bool {
		for (i in 0...axisCount) {
			if (i == except)
				continue;
			var s = qx * axisX[i] + qy * axisY[i] + qz * axisZ[i];
			var slack = (highs[i] - lows[i]) * ROUNDING + ROUNDING;
			if (s < lows[i] - slack || s > highs[i] + slack)
				return false;
		}
		return true;
	}

	override function separation(px:Float, py:Float, pz:Float, hx:Float, hy:Float, hz:Float, hs:Float, r:Float):Float {
		build(hx, hy, hz, hs, r);
		return separationOf(px - x, py - y, pz - z);
	}

	// The separation of a place from the last widened triangle's middle, its normal written.
	function separationOf(qx:Float, qy:Float, qz:Float):Float {
		var most = Math.NEGATIVE_INFINITY, side = 0, sign = 1.;
		for (i in 0...axisCount) {
			var s = qx * axisX[i] + qy * axisY[i] + qz * axisZ[i];
			var below = lows[i] - s, above = s - highs[i];
			var apart = above >= below ? above : below;
			if (apart > most) {
				most = apart;
				side = i;
				sign = above >= below ? 1 : -1;
			}
		}
		WorldShape3d.normalX = axisX[side] * sign;
		WorldShape3d.normalY = axisY[side] * sign;
		WorldShape3d.normalZ = axisZ[side] * sign;
		var round = WorldShape3d.widened;
		if (round == 0 || most <= 0)
			return most - round;
		// Outside: on the face nearest along its normal, or nearest one of the edges.
		if (side < faces
			&& within(qx - WorldShape3d.normalX * most, qy - WorldShape3d.normalY * most, qz - WorldShape3d.normalZ * most, side))
			return most - round;
		WorldShape3d.nearest = Math.POSITIVE_INFINITY;
		edges(qx, qy, qz, 0, 0, 0, true);
		return WorldShape3d.fromNearest();
	}

	// The edges of the triangle widened by a round body's segment, each a capsule of the radius: each edge at either end of the segment,
	// and the segment at each corner. Swept, the first meeting written (nearest false), or the nearest found (nearest true).
	function edges(qx:Float, qy:Float, qz:Float, dx:Float, dy:Float, dz:Float, nearest:Bool):Void {
		var by = reachY;
		for (k in 0...3) {
			var sx = k == 0 ? x0 : k == 1 ? x1 : x2,
				sy = k == 0 ? y0 : k == 1 ? y1 : y2,
				sz = k == 0 ? z0 : k == 1 ? z1 : z2;
			var ex = k == 0 ? x1 : k == 1 ? x2 : x0,
				ey = k == 0 ? y1 : k == 1 ? y2 : y0,
				ez = k == 0 ? z1 : k == 1 ? z2 : z0;
			var mx = (sx + ex) / 2, my = (sy + ey) / 2, mz = (sz + ez) / 2;
			var hx = (ex - sx) / 2, hy = (ey - sy) / 2, hz = (ez - sz) / 2;
			edge(qx - mx, qy - my - by, qz - mz, hx, hy, hz, dx, dy, dz, nearest);
			if (by > 0) {
				edge(qx - mx, qy - my + by, qz - mz, hx, hy, hz, dx, dy, dz, nearest);
				edge(qx - sx, qy - sy, qz - sz, 0, by, 0, dx, dy, dz, nearest);
			}
		}
	}

	static inline function edge(qx:Float, qy:Float, qz:Float, hx:Float, hy:Float, hz:Float, dx:Float, dy:Float, dz:Float, nearest:Bool):Void {
		if (nearest)
			WorldShape3d.toSegment(qx, qy, qz, hx, hy, hz);
		else
			WorldShape3d.capsule(qx, qy, qz, hx, hy, hz, WorldShape3d.widened, dx, dy, dz);
	}
}
