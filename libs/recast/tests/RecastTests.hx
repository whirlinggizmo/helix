import haxe.io.FPHelper;
import helix.math.Random;
import helix.math.Vector3;
import helix.recast.NavigationMesh3dOptions;
import helix.recast.NavigationMeshData;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** Checks helix-recast on a page's module (Node) and natively: a path around a wall, up a step and a ramp and not up what is too high or
	too steep, under a bridge and not under a low one, to a place that can't be reached, and what is refused. Prints the checks and a
	digest of the corners of many paths through a level of random boxes, as 32-bit floats, which helix.py compares between the targets. */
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
		check(path.reachesEnd && path.cornerCount >= 4 && path.cornerCount <= 5, 'the path turns around the wall\'s end: ${path.cornerCount} corners');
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
		check(data.findPath(from, new Vector3(5, 0, 40), path) && path.reachesEnd && path.getCorner(path.cornerCount - 1).z > 5,
			"an end beyond the floor is moved to its edge");
		check(!data.findPath(new Vector3(0, 30, 0), to, path)
			&& path.cornerCount == 0
			&& !path.reachesEnd, "a start in the air doesn't have a path");
		check(!data.findPath(from, new Vector3(Math.NaN, 0, 0), path), "a place that isn't a number doesn't have a path");
		data.dispose();
		data.dispose();
		check(!data.findPath(from, to, path), "a path isn't found on a disposed mesh");

		// The wall across the whole floor.
		empty();
		floor(-8, -6, 8, 6);
		box(-.25, 0, -6, .25, 3, 6);
		data = build(agent);
		check(data.findPath(from, to, path) && !path.reachesEnd, "an end that can't be reached is reported");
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
			check(path.reachesEnd == (step < .4), 'a step of $step');
			if (path.reachesEnd)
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
			check(path.reachesEnd == (rise < 4), 'a ramp of $rise over 4');
			data.dispose();
			var steep = build({
				radius: .4,
				height: 1.8,
				stepHeight: .4,
				maxSlope: 1
			});
			check(steep.findPath(from, new Vector3(6, rise, 0), path)
				&& path.reachesEnd, "a steeper slope is walked up when it's allowed");
			steep.dispose();
		}

		// A bridge across the only way, high and low.
		for (under in [2.2, 1.4]) {
			empty();
			floor(-8, -6, 8, 6);
			box(-1, under, -6, 1, 6, 6);
			data = build(agent);
			data.findPath(from, to, path);
			check(path.reachesEnd == (under > 1.8), 'a bridge $under above the ground');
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

		var digest = digest();
		var report = haxe.Json.stringify({passed: true, checks: checks, digest: digest});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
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
		data.dispose();
		return '${StringTools.hex(hash, 8)} $found $corners';
	}
}
