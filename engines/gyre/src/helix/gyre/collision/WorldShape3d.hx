package helix.gyre.collision;

/** A solid or a trigger in a layer's units, a sphere, a capsule or a box turned and scaled (a parallelepiped), and the tests of a moving
	body against it: a box upright, a capsule upright or a sphere, or a point, as a ray's.

	The body is tested as its middle, a point, against this shape widened by the body's shape. Each shape is a core, widened by a
	radius: a sphere's core is its middle, a capsule's the segment between its ends' middles, and a box's the box itself, of radius 0.
	The widened shape is the cores' sum, a solid of up to six edges' directions (a zonotope), widened by the two radii's sum. Its flat
	faces are where it lies between its pairs of sides, at each pair of edges' directions: the sum of two boxes is exactly that. Its
	rounded parts are where it is within the radius of the sum's edges: a cylinder along each edge, its ends round.

	A body's box is provided as its half sizes (`hx`, `hy`, `hz`), a capsule's by its half segment upward (`hs`) and its radius (`r`), a
	sphere's by its radius alone; all 0 is a point. A test's result is written into statics (`hitAt`, `normalX`, `normalY`, `normalZ`),
	so a test doesn't allocate.

	A mesh collider's shape is its box alone (`MESH`), which lists it in the grid: its triangles near a test are each a shape of their own
	(`WorldTriangle3d`), met by the same tests. */
@:noCompletion
@:allow(helix.gyre)
class WorldShape3d {
	// The shape's kinds.
	static inline final SPHERE = 0;
	static inline final CAPSULE = 1;
	static inline final BOX = 2;
	// A mesh collider's box around its triangles, which aren't tested as it (MeshShape3d.gather), and a triangle (WorldTriangle3d).
	static inline final MESH = 3;
	static inline final TRIANGLE = 4;

	// When a sweep meets the shape, in lengths of the move, and the surface's normal there; and the normal of the last separation.
	static var hitAt = 0.;
	static var normalX = 0.;
	static var normalY = 0.;
	static var normalZ = 0.;

	// How far a sweep may start inside the surface it moves into and still meet it, at 0.
	static var tolerance = 0.;

	// What the caller requires of a test, so one that can't matter ends early: a separation past enough may be any past it, its normal not
	// written; and a sweep that meets the shape at before or later isn't reported. Each is set for a caller's tests and unset after.
	static var enough = Math.POSITIVE_INFINITY;
	static var before = Math.POSITIVE_INFINITY;

	// Whether the shape has a size, and all its numbers are finite. One that doesn't isn't tested.
	var valid = false;
	// The kind.
	var kind = SPHERE;
	// The middle.
	var x = 0.;
	var y = 0.;
	var z = 0.;
	// A sphere's or a capsule's radius, or 0 for a box.
	var radius = 0.;
	// A capsule's half segment, from its middle to one end's middle.
	var sx = 0.;
	var sy = 0.;
	var sz = 0.;
	// A box's half axes, turned and scaled: from its middle to the middles of three of its faces.
	var ux = 0.;
	var uy = 0.;
	var uz = 0.;
	var vx = 0.;
	var vy = 0.;
	var vz = 0.;
	var wx = 0.;
	var wy = 0.;
	var wz = 0.;
	// Half the size of the upright box around the shape.
	var ax = 0.;
	var ay = 0.;
	var az = 0.;
	// Whether only a surface facing up stops a body.
	var oneWay = false;
	// The collider the shape is, or the mesh collider of a triangle.
	var owner:Null<Collider3d> = null;
	// The last turn (Motion3d.turn) in which the body couldn't be moved out of it.
	var stuckIn = -1;
	// A mesh collider's triangles in the layer, by their index in its tree, each created as it is first gathered; and the count of the
	// collider's placings, a triangle of an earlier placing placed again as it is gathered.
	var triangles:Null<Array<Null<WorldTriangle3d>>> = null;
	var placing = 0;

	function new() {}

	static inline function finite(value:Float):Bool
		return value - value == 0;

	// Placed as a sphere.
	function placeSphere(x:Float, y:Float, z:Float, radius:Float):Void {
		kind = SPHERE;
		this.x = x;
		this.y = y;
		this.z = z;
		this.radius = radius;
		ax = ay = az = radius;
		valid = radius > 0 && finite(x) && finite(y) && finite(z) && finite(radius);
	}

	// Placed as a capsule of a half segment and a radius.
	function placeCapsule(x:Float, y:Float, z:Float, sx:Float, sy:Float, sz:Float, radius:Float):Void {
		kind = CAPSULE;
		this.x = x;
		this.y = y;
		this.z = z;
		this.sx = sx;
		this.sy = sy;
		this.sz = sz;
		this.radius = radius;
		ax = Math.abs(sx) + radius;
		ay = Math.abs(sy) + radius;
		az = Math.abs(sz) + radius;
		valid = radius > 0 && finite(x) && finite(y) && finite(z) && finite(ax) && finite(ay) && finite(az);
		if (valid && sx == 0 && sy == 0 && sz == 0)
			kind = SPHERE;
	}

	// Placed as a box of half axes u, v and w.
	function placeBox(x:Float, y:Float, z:Float, ux:Float, uy:Float, uz:Float, vx:Float, vy:Float, vz:Float, wx:Float, wy:Float, wz:Float):Void {
		kind = BOX;
		this.x = x;
		this.y = y;
		this.z = z;
		radius = 0;
		this.ux = ux;
		this.uy = uy;
		this.uz = uz;
		this.vx = vx;
		this.vy = vy;
		this.vz = vz;
		this.wx = wx;
		this.wy = wy;
		this.wz = wz;
		ax = Math.abs(ux) + Math.abs(vx) + Math.abs(wx);
		ay = Math.abs(uy) + Math.abs(vy) + Math.abs(wy);
		az = Math.abs(uz) + Math.abs(vz) + Math.abs(wz);
		var volume = Math.abs(ux * (vy * wz - vz * wy) + uy * (vz * wx - vx * wz) + uz * (vx * wy - vy * wx));
		valid = volume > 0 && finite(volume) && finite(x) && finite(y) && finite(z) && finite(ax) && finite(ay) && finite(az);
	}

	// Placed as a mesh collider's box: its middle and half sizes, each at least a share of the largest, so a flat mesh's box has a
	// thickness for the grid's cells.
	function placeMesh(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float):Void {
		kind = MESH;
		this.x = x;
		this.y = y;
		this.z = z;
		radius = 0;
		var least = Math.max(ax, Math.max(ay, az)) / 64;
		this.ax = ax > least ? ax : least;
		this.ay = ay > least ? ay : least;
		this.az = az > least ? az : least;
		valid = finite(x) && finite(y) && finite(z) && finite(ax) && finite(ay) && finite(az);
	}

	// Moves a placed shape's middle.
	function moveTo(x:Float, y:Float, z:Float):Void {
		this.x = x;
		this.y = y;
		this.z = z;
	}

	// The widened shape of the last build: its edges' directions as half vectors and their count, its radius, and its pairs of sides:
	// each one's normal, its half width, and the count of them that are faces. A flat sum's pairs after its faces are its sides.
	static final gx:Array<Float> = [for (_ in 0...MOST_EDGES) 0.];
	static final gy:Array<Float> = [for (_ in 0...MOST_EDGES) 0.];
	static final gz:Array<Float> = [for (_ in 0...MOST_EDGES) 0.];
	static var edgeCount = 0;
	static var widened = 0.;
	static final nx:Array<Float> = [for (_ in 0...MOST_SIDES) 0.];
	static final ny:Array<Float> = [for (_ in 0...MOST_SIDES) 0.];
	static final nz:Array<Float> = [for (_ in 0...MOST_SIDES) 0.];
	static final halves:Array<Float> = [for (_ in 0...MOST_SIDES) 0.];
	static var sideCount = 0;
	static var faceCount = 0;

	static inline final MOST_EDGES = 6;
	static inline final MOST_SIDES = 15;
	// How much of a length a rounding may differ by: the share of its length a direction may lean out of a plane and be in it, and the
	// share of a side's half width a place may be past it and be on it.
	static inline final ROUNDING = 1e-9;

	// The shape widened by a body's: its edges' directions, its radius and its pairs of sides.
	function widen(hx:Float, hy:Float, hz:Float, hs:Float, r:Float):Void {
		edgeCount = 0;
		widened = radius + r;
		if (kind == BOX) {
			addEdge(ux, uy, uz);
			addEdge(vx, vy, vz);
			addEdge(wx, wy, wz);
		} else if (kind == CAPSULE)
			addEdge(sx, sy, sz);
		if (hx > 0)
			addEdge(hx, 0, 0);
		if (hy > 0)
			addEdge(0, hy, 0);
		if (hz > 0)
			addEdge(0, 0, hz);
		if (hs > 0)
			addEdge(0, hs, 0);
		sideCount = faceCount = 0;
		if (edgeCount == 2) {
			// A flat sum: its face, then its sides along each edge's direction.
			var cx = gy[0] * gz[1] - gz[0] * gy[1],
				cy = gz[0] * gx[1] - gx[0] * gz[1],
				cz = gx[0] * gy[1] - gy[0] * gx[1];
			addSide(cx, cy, cz);
			faceCount = sideCount;
			if (faceCount == 1) {
				addSide(cy * gz[0] - cz * gy[0], cz * gx[0] - cx * gz[0], cx * gy[0] - cy * gx[0]);
				addSide(cy * gz[1] - cz * gy[1], cz * gx[1] - cx * gz[1], cx * gy[1] - cy * gx[1]);
			}
			return;
		}
		if (edgeCount < 3)
			return;
		for (i in 0...edgeCount - 1)
			for (j in i + 1...edgeCount) {
				var cx = gy[i] * gz[j] - gz[i] * gy[j],
					cy = gz[i] * gx[j] - gx[i] * gz[j],
					cz = gx[i] * gy[j] - gy[i] * gx[j];
				var squared = cx * cx + cy * cy + cz * cz;
				var li = gx[i] * gx[i] + gy[i] * gy[i] + gz[i] * gz[i],
					lj = gx[j] * gx[j] + gy[j] * gy[j] + gz[j] * gz[j];
				if (squared > 1e-24 * li * lj)
					addSide(cx, cy, cz);
			}
		faceCount = sideCount;
		// The most upright pair first, so a move that meets an edge exactly meets the floor.
		var best = 0;
		for (i in 1...sideCount)
			if (Math.abs(ny[i]) > Math.abs(ny[best]))
				best = i;
		if (best != 0) {
			var t = nx[0];
			nx[0] = nx[best];
			nx[best] = t;
			t = ny[0];
			ny[0] = ny[best];
			ny[best] = t;
			t = nz[0];
			nz[0] = nz[best];
			nz[best] = t;
			t = halves[0];
			halves[0] = halves[best];
			halves[best] = t;
		}
	}

	// An edge's direction added, or added to one it is exactly parallel with.
	static function addEdge(x:Float, y:Float, z:Float):Void {
		for (i in 0...edgeCount) {
			var cx = gy[i] * z - gz[i] * y,
				cy = gz[i] * x - gx[i] * z,
				cz = gx[i] * y - gy[i] * x;
			if (cx == 0 && cy == 0 && cz == 0) {
				if (gx[i] * x + gy[i] * y + gz[i] * z < 0) {
					x = -x;
					y = -y;
					z = -z;
				}
				gx[i] += x;
				gy[i] += y;
				gz[i] += z;
				return;
			}
		}
		gx[edgeCount] = x;
		gy[edgeCount] = y;
		gz[edgeCount] = z;
		edgeCount++;
	}

	// A pair of sides added along a direction, its half width the edges' reach along it.
	static function addSide(x:Float, y:Float, z:Float):Void {
		var length = Math.sqrt(x * x + y * y + z * z);
		if (!(length > 0))
			return;
		x /= length;
		y /= length;
		z /= length;
		var half = 0.;
		for (k in 0...edgeCount)
			half += Math.abs(gx[k] * x + gy[k] * y + gz[k] * z);
		nx[sideCount] = x;
		ny[sideCount] = y;
		nz[sideCount] = z;
		halves[sideCount] = half;
		sideCount++;
	}

	// Whether a body's middle moving from px, py, pz by dx, dy, dz meets the shape, from outside it: writes hitAt, which may be past 1,
	// and the normal.
	function sweep(px:Float, py:Float, pz:Float, hx:Float, hy:Float, hz:Float, hs:Float, r:Float, dx:Float, dy:Float, dz:Float):Bool {
		var qx = px - x, qy = py - y, qz = pz - z;
		widen(hx, hy, hz, hs, r);
		var round = widened;
		if (edgeCount < 2)
			return sweepRound(qx, qy, qz, dx, dy, dz, separationOf(qx, qy, qz));
		enterAt = Math.NEGATIVE_INFINITY;
		leaveAt = Math.POSITIVE_INFINITY;
		for (i in 0...sideCount)
			if (!slab(qx * nx[i] + qy * ny[i] + qz * nz[i], dx * nx[i] + dy * ny[i] + dz * nz[i], halves[i] + round, i))
				return false;
		if (!(enterAt < leaveAt))
			return false;
		var side = enteredSide;
		if (round == 0) {
			hitAt = enterAt;
			normalX = nx[side] * enteredSign;
			normalY = ny[side] * enteredSign;
			normalZ = nz[side] * enteredSign;
			if (hitAt < 0) {
				if (hitAt * (dx * normalX + dy * normalY + dz * normalZ) > tolerance)
					return false;
				hitAt = 0;
			}
			return true;
		}
		if (enterAt >= 0) {
			// Entered a face of the sides widened by the radius: met there when the place under it is on the face.
			var sign = enteredSign;
			var onX = qx + dx * enterAt - nx[side] * sign * round,
				onY = qy + dy * enterAt - ny[side] * sign * round,
				onZ = qz + dz * enterAt - nz[side] * sign * round;
			if (side < faceCount && within(onX, onY, onZ, side)) {
				hitAt = enterAt;
				normalX = nx[side] * sign;
				normalY = ny[side] * sign;
				normalZ = nz[side] * sign;
				return true;
			}
			hitAt = Math.POSITIVE_INFINITY;
			edges(qx, qy, qz, dx, dy, dz, false);
			return hitAt < Math.POSITIVE_INFINITY;
		}
		return sweepRound(qx, qy, qz, dx, dy, dz, separationOf(qx, qy, qz));
	}

	// A sweep of a round shape, or from inside its sides widened: met at once from within the tolerance inside, or where it meets the
	// sum's ends or edges, from the place's separation.
	static function sweepRound(qx:Float, qy:Float, qz:Float, dx:Float, dy:Float, dz:Float, apart:Float):Bool {
		if (apart <= 0) {
			hitAt = 0;
			return apart > -tolerance && dx * normalX + dy * normalY + dz * normalZ < 0;
		}
		hitAt = Math.POSITIVE_INFINITY;
		if (edgeCount == 0)
			ball(qx, qy, qz, widened, dx, dy, dz);
		else if (edgeCount == 1)
			capsule(qx, qy, qz, gx[0], gy[0], gz[0], widened, dx, dy, dz);
		else
			edges(qx, qy, qz, dx, dy, dz, false);
		return hitAt < Math.POSITIVE_INFINITY;
	}

	// When a sweep has entered between every pair of sides so far, which pair and on which side, and when it leaves between one.
	static var enterAt = 0.;
	static var leaveAt = 0.;
	static var enteredSide = 0;
	static var enteredSign = 1.;

	// A pair of sides, at half on either side of the middle along a normal: s and m are the place and the move along it. False when the
	// move is never between them.
	static inline function slab(s:Float, m:Float, half:Float, side:Int):Bool {
		var meets = true;
		if (m > 0) {
			var at = (-half - s) / m;
			if (at > enterAt) {
				enterAt = at;
				enteredSide = side;
				enteredSign = -1;
			}
			at = (half - s) / m;
			if (at < leaveAt)
				leaveAt = at;
		} else if (m < 0) {
			var at = (half - s) / m;
			if (at > enterAt) {
				enterAt = at;
				enteredSide = side;
				enteredSign = 1;
			}
			at = (-half - s) / m;
			if (at < leaveAt)
				leaveAt = at;
		} else
			meets = s > -half && s < half;
		return meets;
	}

	// Whether a place is within the sum's pairs of sides other than one, by a rounding.
	static function within(qx:Float, qy:Float, qz:Float, except:Int):Bool {
		for (i in 0...sideCount)
			if (i != except && Math.abs(qx * nx[i] + qy * ny[i] + qz * nz[i]) > halves[i] * (1 + ROUNDING) + ROUNDING)
				return false;
		return true;
	}

	// The sum's edges, each a capsule of the radius: swept, the first meeting written to hitAt and the normal (nearest false), or the
	// nearest's distance written to nearest and its way to nearestX, nearestY, nearestZ (nearest true).
	static function edges(qx:Float, qy:Float, qz:Float, dx:Float, dy:Float, dz:Float, nearest:Bool):Void {
		for (face in 0...faceCount)
			for (sign in 0...2) {
				var fx = sign == 0 ? nx[face] : -nx[face],
					fy = sign == 0 ? ny[face] : -ny[face],
					fz = sign == 0 ? nz[face] : -nz[face];
				// The face's middle: each edge's direction out of its plane, toward the face.
				var cx = 0., cy = 0., cz = 0.;
				for (k in 0...edgeCount) {
					var along = gx[k] * fx + gy[k] * fy + gz[k] * fz;
					if (Math.abs(along) <= ROUNDING * length(k))
						continue;
					var s = along > 0 ? 1 : -1;
					cx += gx[k] * s;
					cy += gy[k] * s;
					cz += gz[k] * s;
				}
				// Each edge of the face: along a direction in its plane, at the face's middle moved by the others in it, toward a side.
				for (a in 0...edgeCount) {
					if (Math.abs(gx[a] * fx + gy[a] * fy + gz[a] * fz) > ROUNDING * length(a))
						continue;
					var mx = fy * gz[a] - fz * gy[a],
						my = fz * gx[a] - fx * gz[a],
						mz = fx * gy[a] - fy * gx[a];
					for (way in 0...2) {
						var s = way == 0 ? 1 : -1;
						var ex = cx, ey = cy, ez = cz;
						for (b in 0...edgeCount) {
							if (b == a || Math.abs(gx[b] * fx + gy[b] * fy + gz[b] * fz) > ROUNDING * length(b))
								continue;
							var toward = (gx[b] * mx + gy[b] * my + gz[b] * mz) * s;
							var t = toward > 0 ? 1 : toward < 0 ? -1 : 0;
							ex += gx[b] * t;
							ey += gy[b] * t;
							ez += gz[b] * t;
						}
						if (nearest)
							toSegment(qx - ex, qy - ey, qz - ez, gx[a], gy[a], gz[a]);
						else
							capsule(qx - ex, qy - ey, qz - ez, gx[a], gy[a], gz[a], widened, dx, dy, dz);
					}
				}
			}
	}

	static inline function length(k:Int):Float
		return Math.sqrt(gx[k] * gx[k] + gy[k] * gy[k] + gz[k] * gz[k]);

	// A point's move against a sphere around a place it is qx, qy, qz from: a meeting sooner than hitAt replaces it.
	static function ball(qx:Float, qy:Float, qz:Float, radius:Float, dx:Float, dy:Float, dz:Float):Void {
		var a = dx * dx + dy * dy + dz * dz, b = qx * dx + qy * dy + qz * dz;
		if (!(b < 0))
			return;
		var under = b * b - a * (qx * qx + qy * qy + qz * qz - radius * radius);
		if (!(under >= 0))
			return;
		var at = (-b - Math.sqrt(under)) / a;
		if (!(at >= 0 && at < hitAt))
			return;
		hitAt = at;
		normalX = (qx + dx * at) / radius;
		normalY = (qy + dy * at) / radius;
		normalZ = (qz + dz * at) / radius;
	}

	// A point's move against a capsule of a half segment a around a place it is qx, qy, qz from: a meeting sooner than hitAt replaces
	// it.
	static function capsule(qx:Float, qy:Float, qz:Float, ax:Float, ay:Float, az:Float, radius:Float, dx:Float, dy:Float, dz:Float):Void {
		var aa = ax * ax + ay * ay + az * az;
		if (aa > 0) {
			var qa = (qx * ax + qy * ay + qz * az) / aa,
				da = (dx * ax + dy * ay + dz * az) / aa;
			// Across the segment: the place and the move.
			var cx = qx - ax * qa, cy = qy - ay * qa, cz = qz - az * qa;
			var mx = dx - ax * da, my = dy - ay * da, mz = dz - az * da;
			var a = mx * mx + my * my + mz * mz,
				b = cx * mx + cy * my + cz * mz,
				c = cx * cx + cy * cy + cz * cz - radius * radius;
			if (a > 0 && b < 0 && c >= 0) {
				var under = b * b - a * c;
				if (under >= 0) {
					var at = (-b - Math.sqrt(under)) / a;
					if (at >= 0 && at < hitAt && Math.abs(qa + da * at) <= 1) {
						hitAt = at;
						normalX = (cx + mx * at) / radius;
						normalY = (cy + my * at) / radius;
						normalZ = (cz + mz * at) / radius;
					}
				}
			}
		}
		ball(qx - ax, qy - ay, qz - az, radius, dx, dy, dz);
		ball(qx + ax, qy + ay, qz + az, radius, dx, dy, dz);
	}

	// The nearest place found so far: its distance squared, and the way from it.
	static var nearest = 0.;
	static var nearestX = 0.;
	static var nearestY = 0.;
	static var nearestZ = 0.;

	// The nearest place on a segment of half a around a place it is qx, qy, qz from, when nearer than the nearest.
	static function toSegment(qx:Float, qy:Float, qz:Float, ax:Float, ay:Float, az:Float):Void {
		var aa = ax * ax + ay * ay + az * az;
		var at = aa > 0 ? (qx * ax + qy * ay + qz * az) / aa : 0;
		if (at > 1)
			at = 1;
		else if (at < -1)
			at = -1;
		var x = qx - ax * at, y = qy - ay * at, z = qz - az * at;
		var squared = x * x + y * y + z * z;
		if (squared < nearest) {
			nearest = squared;
			nearestX = x;
			nearestY = y;
			nearestZ = z;
		}
	}

	// Whether a place in the plane of a face, from the shape's middle, is within the face, one that faces along a normal or its opposite.
	// Of a triangle alone: false of the others.
	function covers(px:Float, py:Float, pz:Float, nx:Float, ny:Float, nz:Float):Bool
		return false;

	// How far a body is from the shape: below 0, how deep it is inside. Writes the normal, out of the shape the shortest way. Between
	// two boxes, outside an edge or a corner, it is at most the distance.
	function separation(px:Float, py:Float, pz:Float, hx:Float, hy:Float, hz:Float, hs:Float, r:Float):Float {
		widen(hx, hy, hz, hs, r);
		return separationOf(px - x, py - y, pz - z);
	}

	// The separation of a place from the last widened shape's middle.
	static function separationOf(qx:Float, qy:Float, qz:Float):Float {
		if (edgeCount < 2) {
			nearest = Math.POSITIVE_INFINITY;
			toSegment(qx, qy, qz, edgeCount == 1 ? gx[0] : 0, edgeCount == 1 ? gy[0] : 0, edgeCount == 1 ? gz[0] : 0);
			return fromNearest();
		}
		var most = Math.NEGATIVE_INFINITY, side = 0, sign = 1.;
		for (i in 0...sideCount) {
			var s = qx * nx[i] + qy * ny[i] + qz * nz[i];
			var apart = Math.abs(s) - halves[i];
			if (apart > most) {
				most = apart;
				side = i;
				sign = s > 0 ? 1 : -1;
			}
		}
		if (most - widened > enough)
			return most - widened;
		normalX = nx[side] * sign;
		normalY = ny[side] * sign;
		normalZ = nz[side] * sign;
		if (widened == 0 || most <= 0)
			return most - widened;
		// Outside: on the face nearest along its normal, or nearest one of the edges.
		if (side < faceCount && within(qx - normalX * most, qy - normalY * most, qz - normalZ * most, side))
			return most - widened;
		nearest = Math.POSITIVE_INFINITY;
		edges(qx, qy, qz, 0, 0, 0, true);
		return fromNearest();
	}

	// The separation from the nearest place found, its normal written.
	static function fromNearest():Float {
		var distance = Math.sqrt(nearest);
		if (distance > 0) {
			normalX = nearestX / distance;
			normalY = nearestY / distance;
			normalZ = nearestZ / distance;
		} else {
			normalX = normalZ = 0;
			normalY = 1;
		}
		return distance - widened;
	}
}
