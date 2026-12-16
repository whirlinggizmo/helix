import helix.geometry.MeshData;
import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
import helix.geometry.Aabb3d;
import helix.math.Matrix4;
import helix.math.Random;
import helix.geometry.Plane;
import helix.geometry.Sphere;
import helix.math.Vector3;

/** Checks Ray3d with the library alone, against hits worked by hand: a plane from either side, along it and behind; a sphere from
	outside, from inside, behind and missed; bounds through each face, from inside, along a face and empty; a triangle from both sides,
	on its edge, off it and without area; a mesh's nearest triangle, moved, and which; distances in the direction's lengths; a ray moved
	by a transform; every hit into the one provided, the one provided unchanged by a miss; and rays at the edges and the corners a closed
	mesh's triangles share, from inside and outside, each meeting one of them, and beside an edge. */
class Ray3dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-12):Bool
		return Math.abs(a - b) <= tolerance;

	static function at(v:Vector3, x:Float, y:Float, z:Float, tolerance = 1e-12):Bool
		return near(v.x, x, tolerance) && near(v.y, y, tolerance) && near(v.z, z, tolerance);

	// Whether a hit is at a distance, a point and a normal.
	static function is(hit:Null<RayHit3d>, distance:Float, point:Array<Float>, normal:Array<Float>, triangle = -1):Bool
		return hit != null
			&& near(hit.distance, distance)
			&& at(hit.point, point[0], point[1], point[2])
			&& at(hit.normal, normal[0], normal[1], normal[2])
			&& hit.triangleIndex == triangle;

	// Rays at the points the triangles of closed convex meshes share, their edges and their corners, under many transforms: from inside, where
	// every point is met, and from outside, at those whose triangles all face the ray's origin. Each ray meets the mesh there, not on
	// its far side.
	static function sharedEdges():Void {
		var random = new Random(11);
		var rays = 0, misses = 0;
		var meshes = [
			MeshData.fromBox(2, 2, 2),
			MeshData.fromBox(.3, 4, 1.7),
			MeshData.fromSphere(1, 6, 4)
		];
		var ray = new Ray3d(), hit = new RayHit3d();
		for (trial in 0...30) {
			var mesh = meshes[trial % meshes.length];
			var axis = random.nextOnSphere();
			var size = random.pick([.01, .1, 1, 10, 100]);
			// Every fourth one isn't turned, so its faces are square to the axes.
			var transform = Matrix4.fromRotation(axis.x, axis.y, axis.z, trial % 4 == 0 ? 0 : random.nextRange(0, 6))
				.append(Matrix4.fromScale(size * random.nextRange(.2, 2), size * random.nextRange(.2, 2), size * random.nextRange(.2, 2)))
				.append(Matrix4.fromTranslation(size * random.nextRange(-9, 9), size * random.nextRange(-9, 9), size * random.nextRange(-9, 9)));
			var placed = new MeshData().copyFrom(mesh);
			var p = placed.positions,
				indices = placed.indices,
				count = placed.triangleCount;
			var corner = new Vector3();
			for (v in 0...placed.vertexCount) {
				transform.transformPoint(p[v * 3], p[v * 3 + 1], p[v * 3 + 2], corner);
				p[v * 3] = corner.x;
				p[v * 3 + 1] = corner.y;
				p[v * 3 + 2] = corner.z;
			}
			// Each triangle's plane, its normal out of the mesh.
			var center = transform.transformPoint(0, 0, 0);
			var planes = [];
			for (k in 0...count) {
				var a = indices[k * 3] * 3,
					b = indices[k * 3 + 1] * 3,
					c = indices[k * 3 + 2] * 3;
				var edge1 = new Vector3(p[b] - p[a], p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]),
					edge2 = new Vector3(p[c] - p[a], p[c + 1] - p[a + 1], p[c + 2] - p[a + 2]);
				var normal = edge1.cross(edge2);
				var plane = Plane.fromPointNormal(p[a], p[a + 1], p[a + 2], normal.x, normal.y, normal.z);
				if (plane.getDistanceTo(center.x, center.y, center.z) > 0)
					plane = Plane.fromPointNormal(p[a], p[a + 1], p[a + 2], -normal.x, -normal.y, -normal.z);
				planes.push(plane);
			}
			for (k in 0...count)
				for (side in 0...3)
					for (at in [0, .5, 1 / 3, random.nextFloat(), random.nextFloat()]) {
						var a = indices[k * 3 + side] * 3,
							b = indices[k * 3 + (side + 1) % 3] * 3;
						var x = p[a] + (p[b] - p[a]) * at,
							y = p[a + 1] + (p[b + 1] - p[a + 1]) * at,
							z = p[a + 2] + (p[b + 2] - p[a + 2]) * at;
						for (inside in [true, false]) {
							var from = inside ? transform.transformPoint(random.nextRange(-.1, .1), random.nextRange(-.1, .1),
								random.nextRange(-.1, .1)) : random.nextOnSphere().scale(size * 12).add(center);
							// From outside, not at the mesh's outline, where a ray may pass beside it.
							var faced = true;
							if (!inside)
								for (plane in planes)
									if (Math.abs(plane.getDistanceTo(x, y, z)) < size * 1e-6
										&& plane.getDistanceTo(from.x, from.y, from.z) < size * 1e-3)
										faced = false;
							if (!faced)
								continue;
							ray.set(from.x, from.y, from.z, x - from.x, y - from.y, z - from.z);
							rays++;
							var met = trial % 2 == 0 ? ray.intersectMesh(mesh, transform, hit) : ray.intersectMesh(placed, null, hit);
							if (met == null || !near(hit.distance, 1, 1e-9))
								misses++;
						}
					}
		}
		check(misses == 0, 'a ray at an edge or a corner that triangles share meets one of them ($misses of $rays rays passed between)');
	}

	// A triangle's edges aimed at from many places, a billionth of its size to each side: met inside the edge, and missed outside it.
	static function besideEdges():Void {
		var random = new Random(5);
		var ray = new Ray3d(), hit = new RayHit3d();
		for (_ in 0...200) {
			var a = random.nextInSphere(3),
				b = random.nextInSphere(3),
				c = random.nextInSphere(3);
			var from = random.nextOnSphere(8);
			var middle = a.add(b).add(c).scale(1 / 3);
			var normal = b.subtract(a).cross(c.subtract(a));
			// Not a sliver, or one seen along its plane.
			if (normal.length < .5 || Math.abs(normal.dot(from.subtract(a))) < normal.length * .2)
				continue;
			for (edge in [[a, b], [b, c], [c, a]]) {
				var point = Vector3.lerp(edge[0], edge[1], random.nextRange(.01, .99));
				for (beside in [1e-9, -1e-9]) {
					var x = point.x + (middle.x - point.x) * beside,
						y = point.y + (middle.y - point.y) * beside,
						z = point.z + (middle.z - point.z) * beside;
					ray.set(from.x, from.y, from.z, x - from.x, y - from.y, z - from.z);
					var met = ray.intersectTriangle(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, hit) != null;
					check(met == (beside > 0), "a ray a billionth of a triangle inside an edge meets it, and outside it misses");
				}
			}
		}
	}

	static function main():Void {
		var ray = new Ray3d();
		check(at(ray.origin, 0, 0, 0) && at(ray.direction, 0, 0, -1), "created at the origin, along -z");
		check(ray.set(1, 2, 3, 0, 0, 2) == ray && at(ray.computePoint(1.5), 1, 2, 6), "a point along it, in the direction's lengths");
		var other = new Ray3d().copyFrom(ray);
		check(at(other.origin, 1, 2, 3) && at(other.direction, 0, 0, 2) && other.origin != ray.origin, "copied");

		// A plane.
		var down = new Ray3d().set(0, 10, 0, 0, -2, 0);
		check(is(down.intersectPlane(Plane.fromPointNormal(0, 0, 0, 0, 1, 0)), 5, [0, 0, 0], [0, 1, 0]), "the ground from above: the direction's lengths");
		check(is(new Ray3d().set(3, -4, 1, 0, 1, 0).intersectPlane(Plane.fromPointNormal(0, 0, 0, 0, 2, 0)), 4, [3, 0, 1], [0, 1, 0]),
			"from below too, its normal the plane's");
		check(is(down.intersectPlane(new Plane(0, 1, 0, -2)), 4, [0, 2, 0], [0, 1, 0]), "a plane away from the origin");
		check(is(new Ray3d().set(4, 0, 0, -1, 0, 0).intersectPlane(Plane.fromPointNormal(1, 1, 0, -1, -1, 0)), 2, [2, 0, 0],
			[-Math.sqrt(.5), -Math.sqrt(.5), 0]),
			"a tilted plane from behind: the normal still the plane's");
		check(new Ray3d().set(0, 10, 0, 1, 0, 0).intersectPlane(Plane.fromPointNormal(0, 0, 0, 0, 1, 0)) == null, "along it: a miss");
		check(new Ray3d().set(0, 10, 0, 0, 1, 0).intersectPlane(Plane.fromPointNormal(0, 0, 0, 0, 1, 0)) == null, "away from it: a miss");

		// A sphere.
		var toSphere = new Ray3d().set(0, 0, 10, 0, 0, -1);
		check(is(toSphere.intersectSphere(new Sphere(0, 0, 0, 2)), 8, [0, 0, 2], [0, 0, 1]), "a sphere from outside: where it enters");
		check(is(new Ray3d().set(0, 0, 0, 1, 0, 0).intersectSphere(new Sphere(0, 0, 0, 2)), 2, [2, 0, 0], [1, 0, 0]),
			"from inside: where it exits, its normal still out");
		check(new Ray3d().set(0, 0, 10, 0, 0, 1).intersectSphere(new Sphere(0, 0, 0, 2)) == null, "behind it: a miss");
		check(new Ray3d().set(3, 0, 10, 0, 0, -1).intersectSphere(new Sphere(0, 0, 0, 2)) == null, "beside it: a miss");
		var grazing = new Ray3d().set(2, 0, 10, 0, 0, -1).intersectSphere(new Sphere(0, 0, 0, 2));
		check(is(grazing, 10, [2, 0, 0], [1, 0, 0]), "touching its edge: met there");
		check(is(toSphere.intersectSphere(new Sphere(0, 1, 3, 2)), 7 - Math.sqrt(3), [0, 0, 3 + Math.sqrt(3)], [0, -.5, Math.sqrt(3) / 2]),
			"a sphere off the ray's line");
		check(toSphere.intersectSphere(new Sphere(0, 0, 0, -1)) == null
			&& toSphere.intersectSphere(new Sphere(0, 0, 0, 2).makeEmpty()) == null,
			"an empty sphere: a miss");

		// Bounds.
		var box = new Aabb3d().set(-1, -2, -3, 1, 2, 3);
		check(is(new Ray3d().set(5, 0, 0, -1, 0, 0).intersectBounds(box), 4, [1, 0, 0], [1, 0, 0]), "bounds through +x");
		check(is(new Ray3d().set(0, -6, 0, 0, 2, 0).intersectBounds(box), 2, [0, -2, 0], [0, -1, 0]), "through -y");
		check(is(new Ray3d().set(.5, .5, 9, 0, 0, -1).intersectBounds(box), 6, [.5, .5, 3], [0, 0, 1]), "through +z");
		check(is(new Ray3d().set(0, 0, 0, 0, 0, -1).intersectBounds(box), 3, [0, 0, -3], [0, 0, -1]),
			"from inside: where it exits, its normal out of that face");
		check(is(new Ray3d().set(-5, 3, 0, 2, -1, 0).intersectBounds(box), 2, [-1, 1, 0], [-1, 0, 0]), "slanting in through -x");
		check(new Ray3d().set(5, 0, 0, 1, 0, 0).intersectBounds(box) == null, "behind it: a miss");
		check(new Ray3d().set(5, 5, 0, -1, 0, 0).intersectBounds(box) == null, "beside it, along it: a miss");
		check(new Ray3d().set(0, 0, 0, 1, 0, 0).intersectBounds(new Aabb3d()) == null, "empty bounds: a miss");

		// A triangle, counterclockwise from +z.
		var front = new Ray3d().set(.25, .25, 5, 0, 0, -1),
			back = new Ray3d().set(.25, .25, -5, 0, 0, 1);
		check(is(front.intersectTriangle(0, 0, 0, 1, 0, 0, 0, 1, 0), 5, [.25, .25, 0], [0, 0, 1]), "a triangle from its front");
		check(is(back.intersectTriangle(0, 0, 0, 1, 0, 0, 0, 1, 0), 5, [.25, .25, 0], [0, 0, 1]), "from its back, its normal its front's");
		check(new Ray3d().set(.6, .6, 5, 0, 0, -1).intersectTriangle(0, 0, 0, 1, 0, 0, 0, 1, 0) == null, "beside it: a miss");
		check(new Ray3d().set(.5, .5, 5, 0, 0, -1).intersectTriangle(0, 0, 0, 1, 0, 0, 0, 1, 0) != null, "on its edge: met");
		check(new Ray3d().set(0, 0, 5, 1, 0, 0).intersectTriangle(0, 0, 0, 1, 0, 0, 0, 1, 0) == null, "along its plane: a miss");
		check(front.intersectTriangle(0, 0, 0, 1, 0, 0, 2, 0, 0) == null, "without area: a miss");
		check(new Ray3d().set(.25, .25, -5, 0, 0, -1).intersectTriangle(0, 0, 0, 1, 0, 0, 0, 1, 0) == null, "behind: a miss");

		// A mesh: a box 2 across, moved to x 10.
		var cube = MeshData.fromBox(2, 2, 2),
			placed = Matrix4.fromTranslation(10, 0, 0);
		var along = new Ray3d().set(0, .5, .25, 1, 0, 0);
		var hit = along.intersectMesh(cube, placed);
		check(hit != null && near(hit.distance, 9) && at(hit.point, 9, .5, .25) && at(hit.normal, -1, 0, 0), "a mesh moved: its nearest face, in the world");
		var hitTriangle = hit.triangleIndex,
			p = cube.positions,
			i = cube.indices;
		var normalX = 0.;
		for (c in 0...3)
			normalX += p[i[hitTriangle * 3 + c] * 3];
		check(hitTriangle >= 0 && normalX == -3, "its triangle, counted as the indices list them: one of the -x face's");
		check(new Ray3d().set(5, .5, .25, 1, 0, 0).intersectMesh(cube) == null, "behind it: a miss");
		var inside = new Ray3d().set(0, .5, .25, 1, 0, 0).intersectMesh(cube);
		check(inside != null && near(inside.distance, 1) && at(inside.normal, 1, 0, 0), "from inside a closed mesh: where it exits");
		var flat = MeshData.fromBox(2, 2, 2).toUnindexed();
		var unindexed = along.intersectMesh(flat, placed);
		check(unindexed != null && near(unindexed.distance, 9) && unindexed.triangleIndex == hitTriangle, "without indices, the same triangle");

		// Into the hit provided; a miss doesn't change it.
		var given = new RayHit3d();
		check(toSphere.intersectSphere(new Sphere(0, 0, 0, 2), given) == given && near(given.distance, 8), "a hit into the one provided");
		check(toSphere.intersectSphere(new Sphere(50, 0, 0, 2), given) == null
			&& near(given.distance, 8)
			&& at(given.point, 0, 0, 2), "a miss: it unchanged");
		check(along.intersectMesh(cube, placed, given) == given
			&& given.triangleIndex == hitTriangle, "a mesh's hit into the one provided");
		check(toSphere.intersectPlane(Plane.fromPointNormal(0, 0, 0, 0, 0, 1), given) == given && given.triangleIndex == -1,
			"another test's: a triangle index of -1");
		var copy = new RayHit3d().copyFrom(given);
		check(copy.distance == given.distance
			&& at(copy.point, given.point.x, given.point.y, given.point.z)
			&& copy.point != given.point, "copied");

		// A ray moved: into a mesh's own space with its transform's inverse.
		var inverse = placed.invert();
		var local = along.transform(inverse);
		check(at(local.origin, -10, .5, .25) && at(local.direction, 1, 0, 0) && local != along, "moved: its origin as a point, its direction not");
		var turned = new Ray3d().set(0, 0, 0, 1, 0, 0);
		check(turned.transform(Matrix4.fromRotation(0, 1, 0, Math.PI / 2), turned) == turned
			&& at(turned.direction, 0, 0, -1, 1e-15), "turned in place");
		var localHit = local.intersectMesh(cube);
		check(localHit != null && near(localHit.distance, hit.distance), "in the mesh's space, the same distance");

		sharedEdges();
		besideEdges();

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
