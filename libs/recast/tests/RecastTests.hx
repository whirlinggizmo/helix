import haxe.io.FPHelper;
import helix.math.Random;
import helix.math.Trig;
import helix.math.Vector3;
import helix.recast.NavigationCrowd;
import helix.recast.NavigationMesh3dOptions;
import helix.recast.NavigationMeshData;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** Checks helix-recast on a page's module (Node) and natively: a path around a wall, up a step and a ramp and not up what is too high or
	too steep, under a bridge and not under a low one, to a place that can't be reached, and what is refused; and a crowd's bodies around
	each other, one that stands and a wall. Prints the checks and a digest of the corners of many paths through a level of random boxes and
	of a crowd's velocities there, as 32-bit floats, which helix.py compares between the targets. */
class RecastTests {
	static var checks = 0;
	static final positions:Array<Float> = [];
	static final indices:Array<Int> = [];

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function throws(call:() -> Void):Bool {
		try {
			call();
		} catch (error:Dynamic) {
			return true;
		}
		return false;
	}

	static function main():Void {
		check(!Recast.loaded && throws(() -> build({radius: .4, height: 1.8})), "a mesh is refused before the module is loaded");
		#if js
		var refused = "";
		Recast.loadAsync(() -> refused = "loaded", reason -> refused = reason, "libs/recast/wasm/absent.wasm");
		check(refused.indexOf("absent.wasm") >= 0 && !Recast.loaded, "a module that isn't there is reported, and may be loaded again");
		#end
		var answered = 0;
		Recast.loadAsync(() -> answered++, null, "libs/recast/wasm/recast.wasm");
		Recast.loadAsync(() -> {
			check(answered == 1, "each request during the load is called back, in order");
			run();
		}, null, "libs/recast/wasm/recast.wasm");
	}

	static function build(options:NavigationMesh3dOptions):Null<NavigationMeshData>
		return NavigationMeshData.fromTriangles(positions, indices, options);

	static function empty():Void {
		positions.resize(0);
		indices.resize(0);
	}

	// A quad's two triangles, its corners counterclockwise from the side it faces.
	static function quad(corners:Array<Float>):Void {
		var first = Std.int(positions.length / 3);
		for (value in corners)
			positions.push(value);
		for (i in [0, 1, 2, 0, 2, 3])
			indices.push(first + i);
	}

	static function floor(left:Float, back:Float, right:Float, front:Float, y = 0.):Void
		quad([left, y, front, right, y, front, right, y, back, left, y, back]);

	static function box(left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float):Void {
		floor(left, back, right, front, top);
		quad([
			left, bottom, back, right, bottom, back, right, bottom, front, left, bottom, front
		]);
		quad([left, bottom, front, right, bottom, front, right, top, front, left, top, front]);
		quad([right, bottom, back, left, bottom, back, left, top, back, right, top, back]);
		quad([right, bottom, front, right, bottom, back, right, top, back, right, top, front]);
		quad([left, bottom, back, left, bottom, front, left, top, front, left, top, back]);
	}

	static function near(place:Vector3, x:Float, y:Float, z:Float, tolerance:Float):Bool
		return Math.abs(place.x - x) <= tolerance && Math.abs(place.y - y) <= tolerance && Math.abs(place.z - z) <= tolerance;

	static function run():Void {
		var path = new NavigationPath3d();
		var from = new Vector3(-5, .9, 0), to = new Vector3(5, 0, 0);
		var agent:NavigationMesh3dOptions = {radius: .4, height: 1.8, stepHeight: .4};

		// A wall from the back edge to z 3 of a floor to z 6.
		floor(-8, -6, 8, 6);
		box(-.25, 0, -6, .25, 3, 3);
		var data = build(agent);
		check(data != null && data.findPath(from, to, path), "a path is found from a body's middle");
		check(!path.isPartial && path.cornerCount >= 4 && path.cornerCount <= 5, 'the path turns around the wall\'s end: ${path.cornerCount} corners');
		check(near(path.getCorner(0), -5, 0, 0, .1) && near(path.getCorner(path.cornerCount - 1), 5, 0, 0, .1),
			"it runs from the start to the end, on the ground");
		var corner = new Vector3();
		check(path.getCorner(1, corner) == corner, "a corner is written to the place it's passed");
		for (i in 1...path.cornerCount - 1) {
			path.getCorner(i, corner);
			var acrossX = Math.max(Math.abs(corner.x) - .25, 0),
				acrossZ = Math.max(corner.z - 3, 0);
			var away = Math.sqrt(acrossX * acrossX + acrossZ * acrossZ);
			check(away > .3 && away < .75, 'corner $i is about the radius from the wall: ${corner.x} ${corner.z}, $away');
		}
		check(throws(() -> path.getCorner(path.cornerCount)) && throws(() -> path.getCorner(-1)), "another corner throws");
		check(data.findPath(from, new Vector3(5, 0, 40), path) && !path.isPartial && path.getCorner(path.cornerCount - 1).z > 5,
			"an end beyond the floor is moved to its edge");
		check(!data.findPath(new Vector3(0, 30, 0), to, path)
			&& path.cornerCount == 0
			&& !path.isPartial, "a start in the air doesn't have a path");
		check(!data.findPath(from, new Vector3(Math.NaN, 0, 0), path), "a place that isn't a number doesn't have a path");
		data.dispose();
		data.dispose();
		check(!data.findPath(from, to, path), "a path isn't found on a disposed mesh");

		// The wall across the whole floor.
		empty();
		floor(-8, -6, 8, 6);
		box(-.25, 0, -6, .25, 3, 6);
		data = build(agent);
		check(data.findPath(from, to, path) && path.isPartial, "an end that can't be reached is reported");
		check(near(path.getCorner(path.cornerCount - 1), -.65, 0, 0, .25), "the path leads to the reachable place nearest it");
		var other = build(agent);
		data.dispose();
		check(other.findPath(from, to, path), "a mesh is separate from another");
		other.dispose();

		// A step, low and high.
		for (step in [.35, .7]) {
			empty();
			floor(-8, -6, 0, 6);
			box(0, 0, -6, 8, step, 6);
			data = build(agent);
			data.findPath(from, new Vector3(5, step, 0), path);
			check(path.isPartial != (step < .4), 'a step of $step');
			if (!path.isPartial)
				check(near(path.getCorner(path.cornerCount - 1), 5, step, 0, .1), "the path ends on the step");
			data.dispose();
		}

		// A ramp 4 along, gentle and steep.
		for (rise in [3., 5.]) {
			empty();
			floor(-8, -6, 0, 6);
			quad([0, 0, 6, 4, rise, 6, 4, rise, -6, 0, 0, -6]);
			floor(4, -6, 8, 6, rise);
			data = build(agent);
			data.findPath(from, new Vector3(6, rise, 0), path);
			check(path.isPartial != (rise < 4), 'a ramp of $rise over 4');
			data.dispose();
			var steep = build({
				radius: .4,
				height: 1.8,
				stepHeight: .4,
				maxSlope: 1
			});
			check(steep.findPath(from, new Vector3(6, rise, 0), path)
				&& !path.isPartial, "a steeper slope is walked up when it's allowed");
			steep.dispose();
		}

		// A bridge across the only way, high and low.
		for (under in [2.2, 1.4]) {
			empty();
			floor(-8, -6, 8, 6);
			box(-1, under, -6, 1, 6, 6);
			data = build(agent);
			data.findPath(from, to, path);
			check(path.isPartial != (under > 1.8), 'a bridge $under above the ground');
			data.dispose();
		}

		empty();
		check(build(agent) == null, "without a triangle there isn't a mesh");
		quad([0, 0, 0, 4, 0, 0, 4, 4, 0, 0, 4, 0]);
		check(build(agent) == null, "a wall alone isn't walked on");
		indices.push(4);
		indices.push(5);
		indices.push(9);
		check(throws(() -> build(agent)), "an index without a corner throws");
		check(throws(() -> build({radius: 0, height: 1.8}))
			&& throws(() -> build({radius: .4, height: Math.NaN})), "a body without a size throws");

		crowds();
		var digest = digest();
		var report = haxe.Json.stringify({passed: true, checks: checks, digest: digest});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}

	// The least distance between two of a crowd's bodies while each walks from its place toward its goal for a number of steps of a 60th
	// of a second, and how many arrive.
	static function walk(data:NavigationMeshData, places:Array<Vector3>, goals:Array<Vector3>, speeds:Array<Float>, steps:Int):{least:Float, arrived:Int} {
		var crowd = new NavigationCrowd(data);
		crowd.bodyCount = places.length;
		var velocities = [for (_ in places) new Vector3()],
			desired = new Vector3();
		var least = Math.POSITIVE_INFINITY, arrived = 0;
		for (_ in 0...steps) {
			for (i => place in places) {
				var dx = goals[i].x - place.x, dz = goals[i].z - place.z;
				var distance = Math.sqrt(dx * dx + dz * dz);
				var speed = distance < .1 ? 0 : speeds[i] / distance;
				desired.set(dx * speed, 0, dz * speed);
				crowd.setBody(i, place, velocities[i], desired, .4, true);
			}
			crowd.computeVelocities();
			for (i => place in places) {
				var v = crowd.getVelocity(i, velocities[i]);
				check(Math.sqrt(v.x * v.x + v.z * v.z) <= speeds[i] + 1e-2, "a computed velocity isn't faster than the one requested");
				place.x += v.x / 60;
				place.z += v.z / 60;
			}
			for (i in 0...places.length)
				for (j in 0...i) {
					var dx = places[i].x - places[j].x,
						dz = places[i].z - places[j].z;
					least = Math.min(least, Math.sqrt(dx * dx + dz * dz));
				}
		}
		for (i => place in places)
			if (Math.abs(place.x - goals[i].x) + Math.abs(place.z - goals[i].z) < .3)
				arrived++;
		crowd.dispose();
		return {least: least, arrived: arrived};
	}

	static function crowds():Void {
		empty();
		floor(-10, -10, 10, 10);
		box(-10, 0, 3, 10, 3, 3.5);
		var data = build({radius: .4, height: 1.8});
		var crowd = new NavigationCrowd(data);
		crowd.bodyCount = 2;
		var v = new Vector3(),
			ahead = new Vector3(3, 0, 0),
			still = new Vector3();
		crowd.setBody(0, new Vector3(-2, .9, 0), ahead, ahead, .4, true);
		crowd.setBody(1, new Vector3(6, .9, -6), still, still, .4, true);
		crowd.computeVelocities();
		check(near(crowd.getVelocity(0, v), 3, 0, 0, 1e-6), "a body without others near it has the velocity it requested");
		crowd.setBody(1, new Vector3(0, .9, 0), still, still, .4, true);
		crowd.computeVelocities();
		check(Math.abs(crowd.getVelocity(0, v).z) > .1, "it turns aside for one in its way");
		check(near(crowd.getVelocity(1, v), 0, 0, 0, 0), "one that stands isn't moved");
		crowd.setBody(0, new Vector3(-2, .9, 0), ahead, ahead, .4, false);
		crowd.computeVelocities();
		check(near(crowd.getVelocity(0, v), 3, 0, 0, 0), "one that doesn't avoid others doesn't turn");
		crowd.setBody(0, new Vector3(-2, .9, 0), ahead, ahead, .4, true);
		crowd.setBody(1, new Vector3(0, 3, 0), still, still, .4, true);
		crowd.computeVelocities();
		check(near(crowd.getVelocity(0, v), 3, 0, 0, 0), "one on another floor isn't in the way");
		check(throws(() -> crowd.getVelocity(2))
			&& throws(() -> crowd.setBody(-1, still, still, still, .4, true)), "a body past the count throws");
		crowd.bodyCount = 1;
		crowd.bodyCount = 2;
		crowd.computeVelocities();
		check(near(crowd.getVelocity(1, v), 0, 0, 0, 0), "a body added again is at rest");

		var past = walk(data, [new Vector3(-4, 0, 0)], [new Vector3(4, 0, 0)], [3.], 200);
		check(past.arrived == 1, "a body alone arrives");
		past = walk(data, [new Vector3(-4, 0, 0), new Vector3(4, 0, 0)], [new Vector3(4, 0, 0), new Vector3(-4, 0, 0)], [3., 3], 300);
		check(past.arrived == 2 && past.least > .75, 'two that meet pass each other: ${past.arrived} at ${past.least}');
		past = walk(data, [new Vector3(-4, 0, 0), new Vector3(0, 0, 0)], [new Vector3(4, 0, 0), new Vector3(0, 0, 0)], [3., 3], 300);
		check(past.arrived == 2 && past.least > .75, 'one passes another that stands: ${past.arrived} at ${past.least}');
		// By the wall at z 3 there is room on one side alone.
		past = walk(data, [new Vector3(-4, 0, 2.5), new Vector3(0, 0, 2.5)], [new Vector3(4, 0, 2.5), new Vector3(0, 0, 2.5)], [3., 3], 300);
		check(past.arrived == 2 && past.least > .75, 'and one that stands by a wall: ${past.arrived} at ${past.least}');
		var places = [], goals = [];
		for (i in 0...12) {
			var x = 5 * Trig.cos(i * Math.PI / 6),
				z = 5 * Trig.sin(i * Math.PI / 6) - 3;
			places.push(new Vector3(x, 0, z));
			goals.push(new Vector3(-x, 0, -z - 6));
		}
		past = walk(data, places, goals, [for (_ in places) 3.], 900);
		check(past.arrived == 12 && past.least > .6, 'twelve cross a circle: ${past.arrived} at ${past.least}');

		data.dispose();
		crowd.setBody(0, new Vector3(-2, .9, 0), ahead, ahead, .4, true);
		crowd.setBody(1, new Vector3(0, .9, 0), still, still, .4, true);
		var other = build({radius: .4, height: 1.8});
		crowd.computeVelocities();
		check(near(crowd.getVelocity(0, v), 3, 0, 0, 0), "once its data is disposed, each has the velocity it requested");
		crowd.dispose();
		crowd.dispose();
		crowd.computeVelocities();
		check(near(crowd.getVelocity(0, v), 3, 0, 0, 0), "and once it is disposed itself");
		other.dispose();
	}

	// Paths between random places of a level of random boxes, tall ones and ones low enough to climb.
	static function digest():String {
		empty();
		var random = new Random(11);
		floor(-20, -20, 20, 20);
		for (i in 0...90) {
			var x = random.nextRange(-19, 17), z = random.nextRange(-19, 17);
			box(x, 0, z, x + random.nextRange(.5, 5), random.nextRange(0, 1) < .3 ? .3 : 3, z + random.nextRange(.5, 5));
		}
		var data = build({radius: .4, height: 1.8, stepHeight: .4});
		var path = new NavigationPath3d();
		var from = new Vector3(), to = new Vector3(), corner = new Vector3();
		var hash = 0, found = 0, corners = 0;
		for (i in 0...400) {
			from.set(random.nextRange(-20, 20), .5, random.nextRange(-20, 20));
			to.set(random.nextRange(-20, 20), 0, random.nextRange(-20, 20));
			if (!data.findPath(from, to, path))
				continue;
			found++;
			corners += path.cornerCount;
			for (c in 0...path.cornerCount) {
				path.getCorner(c, corner);
				for (value in [corner.x, corner.y, corner.z])
					hash = (((hash << 5) - hash) + FPHelper.floatToI32(value)) | 0;
			}
		}
		check(found > 200 && corners > 3 * found, 'the level has paths that turn: $found paths, $corners corners');
		// A crowd among those boxes, each body toward its goal, its velocities hashed too.
		var crowd = new NavigationCrowd(data), places = [], goals = [], velocities = [];
		while (places.length < 60) {
			from.set(random.nextRange(-19, 19), 0, random.nextRange(-19, 19));
			if (!data.findPath(from, from, path))
				continue;
			places.push(path.getCorner(0));
			goals.push(new Vector3(random.nextRange(-19, 19), 0, random.nextRange(-19, 19)));
			velocities.push(new Vector3());
		}
		crowd.bodyCount = places.length;
		for (_ in 0...120) {
			for (i => place in places) {
				var dx = goals[i].x - place.x, dz = goals[i].z - place.z;
				var speed = 3 / Math.max(3, Math.sqrt(dx * dx + dz * dz));
				crowd.setBody(i, place, velocities[i], to.set(dx * speed, 0, dz * speed), .4, i % 7 != 0);
			}
			crowd.computeVelocities();
			for (i => place in places) {
				var v = crowd.getVelocity(i, velocities[i]);
				for (value in [v.x, v.z])
					hash = (((hash << 5) - hash) + FPHelper.floatToI32(value)) | 0;
				place.x += v.x / 60;
				place.z += v.z / 60;
			}
		}
		crowd.dispose();
		data.dispose();
		return '${StringTools.hex(hash, 8)} $found $corners';
	}
}
