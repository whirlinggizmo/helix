import helix.geometry.Mesh3d;
import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
import helix.geometry.Aabb3d;
import helix.math.Matrix4;
import helix.geometry.Plane;
import helix.geometry.Sphere;
import helix.math.Vector3;

/** Checks Ray3d with the library alone, against hits worked by hand: a plane from either side, along it and behind; a sphere from
	outside, from inside, behind and missed; bounds through each face, from inside, along a face and empty; a triangle from both sides,
	on its edge, off it and without area; a mesh's nearest triangle, moved, and which; distances in the direction's lengths; a ray moved
	by a transform; and every hit into the one provided, the one provided unchanged by a miss. */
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
		var cube = Mesh3d.fromBox(2, 2, 2),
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
		var flat = Mesh3d.fromBox(2, 2, 2).toUnindexed();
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

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
