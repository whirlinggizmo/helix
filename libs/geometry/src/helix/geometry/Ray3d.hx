package helix.geometry;

import helix.math.Matrix4;
import helix.math.Vector3;

/** Represents a ray: a point it starts from and a direction it extends in, for picking and line of sight.

	A ray meets a plane, a sphere, bounds, a triangle or a mesh at most once: the first point at or after its origin. Starting inside a
	sphere, bounds or a closed mesh, that is where it exits. Each test returns where, as a `RayHit3d`, or null when the ray misses,
	its out unchanged. A hit's distance is how far along the direction it is, in the direction's lengths: with a direction of length 1,
	in world units. With an out, the tests don't allocate.

	Natively the generated C++ is compiled with `-ffp-contract=off` on GCC and clang, so that fused multiply-adds don't change the
	rounding. */
@:buildXml("<files id='haxe'><compilerflag value='-ffp-contract=off' unless='windows'/></files>")
class Ray3d {
	/** Gets the point it starts from. */
	public final origin = new Vector3(0, 0, 0);

	/** Gets the direction it extends in; any length but 0. */
	public final direction = new Vector3(0, 0, -1);

	/** Creates a ray from the origin along -z. */
	public function new() {}

	/** Sets the origin and the direction.

		@param x  The origin's x.
		@param y  Its y.
		@param z  Its z.
		@param dx  The direction's x.
		@param dy  Its y.
		@param dz  Its z.
		@return  This ray. */
	public function set(x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Ray3d {
		origin.set(x, y, z);
		direction.set(dx, dy, dz);
		return this;
	}

	/** Copies another ray into this one.

		@param other  The ray.
		@return  This ray. */
	public function copyFrom(other:Ray3d):Ray3d {
		origin.copyFrom(other.origin);
		direction.copyFrom(other.direction);
		return this;
	}

	/** Returns the point a distance along the ray.

		@param distance  How far, in the direction's lengths.
		@param out  Optional. Set to the point.
		@return  The point. */
	public function computePoint(distance:Float, ?out:Vector3):Vector3 {
		var x = origin.x + direction.x * distance,
			y = origin.y + direction.y * distance,
			z = origin.z + direction.z * distance;
		return out == null ? new Vector3(x, y, z) : out.set(x, y, z);
	}

	/** Returns the ray moved by a transform: its origin as a point, its direction as a direction. A ray converted to a mesh's own space
		with its transform's inverse meets the mesh where the world's ray meets the mesh drawn with the transform.

		@param matrix  The transform.
		@param out  Optional. Set to the moved ray; may be this one.
		@return  The moved ray. */
	public function transform(matrix:Matrix4, ?out:Ray3d):Ray3d {
		if (out == null)
			out = new Ray3d();
		var dx = direction.x, dy = direction.y, dz = direction.z;
		matrix.transformPoint(origin.x, origin.y, origin.z, out.origin);
		matrix.transformDirection(dx, dy, dz, out.direction);
		return out;
	}

	/** Returns where the ray meets a plane, from either side. The hit's normal is the plane's.

		@param plane  The plane.
		@param out  Optional. Set to the hit.
		@return  The hit; null when the ray extends along the plane or away from it. */
	public function intersectPlane(plane:Plane, ?out:RayHit3d):Null<RayHit3d> {
		var normal = plane.normal;
		var denominator = normal.x * direction.x + normal.y * direction.y + normal.z * direction.z;
		if (denominator == 0)
			return null;
		var t = -plane.getDistanceTo(origin.x, origin.y, origin.z) / denominator;
		if (!(t >= 0))
			return null;
		return hit(t, normal.x, normal.y, normal.z, -1, out);
	}

	/** Returns where the ray meets a sphere: where it enters, or from inside, where it exits. The hit's normal points out of the
		sphere.

		@param sphere  The sphere; an empty one is never met.
		@param out  Optional. Set to the hit.
		@return  The hit; null when it misses or the sphere is behind it. */
	public function intersectSphere(sphere:Sphere, ?out:RayHit3d):Null<RayHit3d> {
		var radius = sphere.radius;
		var ox = origin.x - sphere.center.x,
			oy = origin.y - sphere.center.y,
			oz = origin.z - sphere.center.z;
		var a = direction.lengthSquared;
		if (a == 0 || !(radius >= 0))
			return null;
		var b = ox * direction.x + oy * direction.y + oz * direction.z;
		var c = ox * ox + oy * oy + oz * oz - radius * radius;
		var discriminant = b * b - a * c;
		if (discriminant < 0)
			return null;
		var root = Math.sqrt(discriminant);
		var t = (-b - root) / a;
		if (t < 0)
			t = (-b + root) / a;
		if (t < 0)
			return null;
		var px = ox + direction.x * t,
			py = oy + direction.y * t,
			pz = oz + direction.z * t;
		var length = Math.sqrt(px * px + py * py + pz * pz);
		return length == 0 ? hit(t, 0, 0, 0, -1, out) : hit(t, px / length, py / length, pz / length, -1, out);
	}

	/** Returns where the ray meets bounds: where it enters, or from inside, where it exits. The hit's normal points out of the face
		it is on.

		@param bounds  The bounds; empty ones are never met.
		@param out  Optional. Set to the hit.
		@return  The hit; null when it misses or the bounds are behind it. */
	public function intersectBounds(bounds:Aabb3d, ?out:RayHit3d):Null<RayHit3d> {
		if (bounds.isEmpty || direction.lengthSquared == 0)
			return null;
		var near = Math.NEGATIVE_INFINITY, far = Math.POSITIVE_INFINITY;
		var nearAxis = -1, farAxis = -1, nearSign = 0., farSign = 0.;
		for (axis in 0...3) {
			var o = axis == 0 ? origin.x : axis == 1 ? origin.y : origin.z;
			var d = axis == 0 ? direction.x : axis == 1 ? direction.y : direction.z;
			var min = axis == 0 ? bounds.minX : axis == 1 ? bounds.minY : bounds.minZ;
			var max = axis == 0 ? bounds.maxX : axis == 1 ? bounds.maxY : bounds.maxZ;
			if (d == 0) {
				if (o < min || o > max)
					return null;
				continue;
			}
			// Entering through the face the direction meets first, out through the other.
			var enter = ((d > 0 ? min : max) - o) / d,
				leave = ((d > 0 ? max : min) - o) / d;
			if (enter > near) {
				near = enter;
				nearAxis = axis;
				nearSign = d > 0 ? -1 : 1;
			}
			if (leave < far) {
				far = leave;
				farAxis = axis;
				farSign = d > 0 ? 1 : -1;
			}
		}
		if (near > far || far < 0)
			return null;
		var t = near >= 0 ? near : far,
			axis = near >= 0 ? nearAxis : farAxis,
			sign = near >= 0 ? nearSign : farSign;
		return hit(t, axis == 0 ? sign : 0, axis == 1 ? sign : 0, axis == 2 ? sign : 0, -1, out);
	}

	/** Returns where the ray meets a triangle, from either side. The hit's normal is the triangle's front's: the side its corners are
		counterclockwise from.

		@param ax  The first corner's x.
		@param ay  Its y.
		@param az  Its z.
		@param bx  The second corner's x.
		@param by  Its y.
		@param bz  Its z.
		@param cx  The third corner's x.
		@param cy  Its y.
		@param cz  Its z.
		@param out  Optional. Set to the hit.
		@return  The hit; null when it misses, extends along it, or the triangle doesn't have an area. */
	public function intersectTriangle(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:RayHit3d):Null<RayHit3d> {
		var corners = scratch;
		corners[0] = ax;
		corners[1] = ay;
		corners[2] = az;
		corners[3] = bx;
		corners[4] = by;
		corners[5] = bz;
		corners[6] = cx;
		corners[7] = cy;
		corners[8] = cz;
		lookAlong();
		var t = triangleDistance(corners);
		return t < 0 ? null : triangleHit(t, corners, -1, out);
	}

	/** Returns where the ray first meets a mesh's triangles, from either side, as `intersectTriangle` meets each. With a transform,
		the hit's point, normal and distance are in the ray's space, the world's, as the other tests' are.

		A ray at an edge or a corner that triangles share meets one of them, so it doesn't pass through a closed mesh.

		@param mesh  The mesh.
		@param transform  Optional. Where the mesh is: its positions are moved by it. Omitted, they are as they are.
		@param out  Optional. Set to the hit; its `triangleIndex` indicates which, counted in the order the indices (or the vertices)
			list them.
		@return  The nearest hit; null when it doesn't meet any. */
	public function intersectMesh(mesh:MeshData, ?transform:Matrix4, ?out:RayHit3d):Null<RayHit3d> {
		var p = mesh.positions, indices = mesh.indices, m = transform;
		var best = Math.POSITIVE_INFINITY, bestTriangle = -1;
		var corners = scratch;
		lookAlong();
		for (k in 0...mesh.triangleCount) {
			for (c in 0...3) {
				var i = (indices == null ? k * 3 + c : indices[k * 3 + c]) * 3;
				var x = p[i], y = p[i + 1], z = p[i + 2];
				if (m != null) {
					corners[c * 3] = m.m0 * x + m.m4 * y + m.m8 * z + m.m12;
					corners[c * 3 + 1] = m.m1 * x + m.m5 * y + m.m9 * z + m.m13;
					corners[c * 3 + 2] = m.m2 * x + m.m6 * y + m.m10 * z + m.m14;
				} else {
					corners[c * 3] = x;
					corners[c * 3 + 1] = y;
					corners[c * 3 + 2] = z;
				}
			}
			var t = triangleDistance(corners);
			if (t >= 0 && t < best) {
				best = t;
				bestTriangle = k;
				for (i in 0...9)
					found[i] = corners[i];
			}
		}
		if (bestTriangle < 0)
			return null;
		return triangleHit(best, found, bestTriangle, out);
	}

	// A triangle's corners as a test reads them, moved by its transform, and the nearest one's.
	static final scratch = [for (_ in 0...9) 0.];

	static final found = [for (_ in 0...9) 0.];

	// The ray as triangleDistance reads it, set by lookAlong: the axis its direction extends furthest along and the two others (0 for x,
	// 1 for y, 2 for z), and how far it moves along each of those two for each unit along the first.
	static var depthAxis = 2;
	static var acrossAxis = 0;
	static var upAxis = 1;
	static var acrossSlope = 0.;
	static var upSlope = 0.;

	// Sets how triangleDistance reads the ray, called before the first triangle.
	function lookAlong():Void {
		var dx = Math.abs(direction.x),
			dy = Math.abs(direction.y),
			dz = Math.abs(direction.z);
		depthAxis = dz >= dx && dz >= dy ? 2 : dy >= dx ? 1 : 0;
		acrossAxis = (depthAxis + 1) % 3;
		upAxis = (depthAxis + 2) % 3;
		var depth = coordinate(direction, depthAxis);
		acrossSlope = coordinate(direction, acrossAxis) / depth;
		upSlope = coordinate(direction, upAxis) / depth;
	}

	static inline function coordinate(v:Vector3, axis:Int):Float
		return axis == 0 ? v.x : axis == 1 ? v.y : v.z;

	// How far along the ray it meets a triangle, from either side; -1 for not at all. The side of each edge the ray passes on is Woop,
	// Benthin and Wald's watertight test: the corners are projected along the ray, each to the same bits in every triangle it's in, and
	// the product computed for an edge is the exact negative in the triangle across it, so a ray doesn't pass between the two. The
	// distance is Möller and Trumbore's.
	function triangleDistance(corners:Array<Float>):Float {
		// The corners from the ray's origin, along the axis its direction extends furthest along, then across the ray.
		var d = depthAxis, i = acrossAxis, j = upAxis;
		var od = coordinate(origin, d),
			oi = coordinate(origin, i),
			oj = coordinate(origin, j);
		var ad = corners[d] - od,
			bd = corners[3 + d] - od,
			cd = corners[6 + d] - od;
		var ai = corners[i] - oi - acrossSlope * ad,
			aj = corners[j] - oj - upSlope * ad;
		var bi = corners[3 + i] - oi - acrossSlope * bd,
			bj = corners[3 + j] - oj - upSlope * bd;
		var ci = corners[6 + i] - oi - acrossSlope * cd,
			cj = corners[6 + j] - oj - upSlope * cd;
		var u = ci * bj - cj * bi,
			v = ai * cj - aj * ci,
			w = bi * aj - bj * ai;
		// On one side of an edge and on the other of another; exactly on an edge is on both of its sides.
		if ((u < 0 || v < 0 || w < 0) && (u > 0 || v > 0 || w > 0))
			return -1;
		var ax = corners[0], ay = corners[1], az = corners[2];
		var e1x = corners[3] - ax,
			e1y = corners[4] - ay,
			e1z = corners[5] - az;
		var e2x = corners[6] - ax,
			e2y = corners[7] - ay,
			e2z = corners[8] - az;
		var dx = direction.x, dy = direction.y, dz = direction.z;
		var px = dy * e2z - dz * e2y,
			py = dz * e2x - dx * e2z,
			pz = dx * e2y - dy * e2x;
		var det = e1x * px + e1y * py + e1z * pz;
		// Along it, or a triangle without area, to the precision of its sizes.
		var scale = Math.sqrt((e1x * e1x + e1y * e1y + e1z * e1z) * (e2x * e2x + e2y * e2y + e2z * e2z) * (dx * dx + dy * dy + dz * dz));
		if (scale == 0 || Math.abs(det) <= scale * 1e-12)
			return -1;
		var tx = origin.x - ax, ty = origin.y - ay, tz = origin.z - az;
		var qx = ty * e1z - tz * e1y,
			qy = tz * e1x - tx * e1z,
			qz = tx * e1y - ty * e1x;
		var t = (e2x * qx + e2y * qy + e2z * qz) * (1 / det);
		return t >= 0 ? t : -1;
	}

	// The hit on a triangle at a distance, its normal the front's.
	function triangleHit(t:Float, corners:Array<Float>, triangle:Int, out:Null<RayHit3d>):RayHit3d {
		var ax = corners[0], ay = corners[1], az = corners[2];
		var e1x = corners[3] - ax,
			e1y = corners[4] - ay,
			e1z = corners[5] - az;
		var e2x = corners[6] - ax,
			e2y = corners[7] - ay,
			e2z = corners[8] - az;
		var nx = e1y * e2z - e1z * e2y,
			ny = e1z * e2x - e1x * e2z,
			nz = e1x * e2y - e1y * e2x;
		var length = Math.sqrt(nx * nx + ny * ny + nz * nz);
		return hit(t, nx / length, ny / length, nz / length, triangle, out);
	}

	function hit(t:Float, nx:Float, ny:Float, nz:Float, triangle:Int, out:Null<RayHit3d>):RayHit3d {
		if (out == null)
			out = new RayHit3d();
		out.distance = t;
		computePoint(t, out.point);
		out.normal.set(nx, ny, nz);
		out.triangleIndex = triangle;
		return out;
	}
}
