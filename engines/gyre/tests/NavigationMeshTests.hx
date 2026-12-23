import helix.gyre.Body3d;
import helix.gyre.BoxShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.Collider3d;
import helix.gyre.ColliderShape3d;
import helix.gyre.MeshShape3d;
import helix.gyre.NavigationMesh3d;
import helix.gyre.Node3d;
import helix.gyre.ResourceTable;
import helix.gyre.SphereShape;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Vector3;
import helix.recast.NavigationPath3d;
import helix.recast.Recast;

/** Checks Gyre's navigation meshes (`NavigationMesh3d`) over the renderer tests' fakes, on Node and natively, as helix-recast doesn't
	execute on the interpreter: the triangles of each shape at its collider's place, turned, scaled and mirrored; what is built from and
	what is left out; a build that waits for a mesh, one again and one that fails; and a body that follows its path around a wall and up
	stairs to the end. */
@:access(helix.gyre)
@:access(SceneLayer2dTests)
@:access(Collision3dTests)
@:access(MeshCollisionTests)
class NavigationMeshTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static final path = new NavigationPath3d();

	static function start():Node3d {
		MeshCollisionTests.start();
		return Collision3dTests.scene.world.root.add(new Node3d());
	}

	static function solid(under:Node3d, shape:ColliderShape3d, x:Float, y:Float, z:Float):Collider3d {
		var collider = under.add(new Collider3d(shape));
		collider.transform.position.set(x, y, z);
		return collider;
	}

	static function frame():Void
		SceneLayer2dTests.frame(1 / 60);

	static function navigation(level:Node3d):NavigationMesh3d {
		var navigation = new NavigationMesh3d(level, {radius: .4, height: 1.8, stepHeight: .4});
		check(!navigation.ready, "it isn't built as it's created");
		frame();
		return navigation;
	}

	// Whether a path from x -5 leads to x 5, on a floor to 8 across x and 6 across z.
	static function crosses(navigation:NavigationMesh3d):Bool {
		check(navigation.findPath(new Vector3(-5, .9, 0), new Vector3(5, 0, 0), path), "a path is found");
		return path.reachesEnd;
	}

	// The triangles' volume, which is above 0 when they face out, and their box.
	static function measure(collider:Collider3d):{volume:Float, low:Vector3, high:Vector3} {
		var positions:Array<Float> = [], indices:Array<Int> = [];
		collider.shape.addTriangles(collider.computeWorld(), positions, indices);
		var volume = 0., low = new Vector3(1e9, 1e9, 1e9), high = new Vector3(-1e9, -1e9, -1e9);
		var corner = (i:Int) -> new Vector3(positions[3 * i], positions[3 * i + 1], positions[3 * i + 2]);
		for (i in indices) {
			var c = corner(i);
			low.set(Math.min(low.x, c.x), Math.min(low.y, c.y), Math.min(low.z, c.z));
			high.set(Math.max(high.x, c.x), Math.max(high.y, c.y), Math.max(high.z, c.z));
		}
		for (t in 0...Std.int(indices.length / 3)) {
			var a = corner(indices[3 * t]),
				b = corner(indices[3 * t + 1]),
				c = corner(indices[3 * t + 2]);
			volume += (a.x * (b.y * c.z - b.z * c.y) + a.y * (b.z * c.x - b.x * c.z) + a.z * (b.x * c.y - b.y * c.x)) / 6;
		}
		return {volume: volume, low: low, high: high};
	}

	static function spans(m:{volume:Float, low:Vector3, high:Vector3}, x:Float, y:Float, z:Float, middleX:Float, tolerance = .02):Bool
		return Math.abs(m.high.x - m.low.x - x) < tolerance
			&& Math.abs(m.high.y - m.low.y - y) < tolerance
			&& Math.abs(m.high.z - m.low.z - z) < tolerance
			&& Math.abs((m.high.x + m.low.x) / 2 - middleX) < tolerance;

	static function shapes():Void {
		var level = start();
		level.transform.scale.set(2, 2, 2);
		var box = solid(level, new BoxShape(1, 2, 3), 4, 0, 0);
		var m = measure(box);
		check(spans(m, 2, 4, 6, 8) && Math.abs(m.volume - 48) < 1e-6, 'a scaled box, its triangles facing out: ${m.volume}');
		box.transform.scale.x = -1;
		check(measure(box).volume > 47, "a mirrored box's triangles still face out");
		Quaternion.fromAxisAngle(0, 0, 1, Math.PI / 2, box.transform.rotation);
		check(spans(measure(box), 4, 2, 6, 8), "a turned box");
		var ball = solid(level, new SphereShape(.5), 4, 0, 0);
		ball.transform.scale.y = 2;
		m = measure(ball);
		check(spans(m, 4, 4, 4, 8, .1) && m.volume > 0, "a sphere is scaled by its largest axis");
		var capsule = solid(level, new CapsuleShape3d(.5, 3), 4, 0, 0);
		m = measure(capsule);
		check(spans(m, 2, 6, 2, 8, .1) && m.volume > 0, "a capsule's height is from end to end");
		Quaternion.fromAxisAngle(0, 0, 1, Math.PI / 2, capsule.transform.rotation);
		check(spans(measure(capsule), 6, 2, 2, 8, .1), "a capsule on its side");
		var mesh = solid(level, new MeshShape3d(MeshCollisionTests.meshOf(MeshCollisionTests.grid(3, 2, MeshCollisionTests.flat))), 1, 0, 0);
		var up = () -> {
			var positions:Array<Float> = [], indices:Array<Int> = [];
			mesh.shape.addTriangles(mesh.computeWorld(), positions, indices);
			var a = 3 * indices[0], b = 3 * indices[1], c = 3 * indices[2];
			return (positions[b + 2]
				- positions[a + 2]) * (positions[c] - positions[a])
				- (positions[b] - positions[a]) * (positions[c + 2] - positions[a + 2]);
		};
		check(spans(measure(mesh), 12, 0, 12, 2) && up() > 0, "a mesh, facing up");
		mesh.transform.scale.x = -1;
		check(up() > 0, "a mirrored mesh still faces up");
	}

	static function sources():Void {
		var level = start();
		solid(level, new BoxShape(16, 1, 12), 0, -.5, 0);
		var wall = solid(level, new BoxShape(.5, 3, 12), 0, 1.5, 0);
		var mesh = navigation(level);
		check(mesh.ready && !mesh.failed && !crosses(mesh), "a wall across the floor stops the path");
		wall.enabled = false;
		frame();
		check(!crosses(mesh), "it isn't built again by itself");
		mesh.rebuild();
		check(mesh.ready && !crosses(mesh), "the earlier one is used until the frame's end");
		frame();
		check(crosses(mesh), "a disabled collider is left out");
		wall.enabled = true;
		wall.isTrigger = true;
		mesh.rebuild();
		frame();
		check(crosses(mesh), "a trigger is left out");
		wall.isTrigger = false;
		wall.oneWay = true;
		mesh.rebuild();
		frame();
		check(crosses(mesh), "a one-way collider is left out");
		wall.dispose();
		var body = level.add(new Body3d(new BoxShape(.5, 3, 12)));
		body.transform.position.set(0, 1.5, 0);
		body.add(new Collider3d(new BoxShape(.5, 3, 12)));
		mesh.rebuild();
		frame();
		check(crosses(mesh), "a body, and what is under it, is left out");

		var other = new NavigationMesh3d(level, {radius: 7, height: 1.8});
		frame();
		check(!other.ready && other.failed && !other.findPath(new Vector3(), new Vector3(), path) && path.cornerCount == 0,
			"a level without room for the body is reported");
		other.dispose();
		mesh.dispose();
		check(!mesh.ready && !mesh.findPath(new Vector3(-5, 0, 0), new Vector3(5, 0, 0), path), "a path isn't found on a disposed one");
		mesh.rebuild();
		frame();
		check(!mesh.ready, "a disposed one isn't built again");

		var again = navigation(level);
		check(again.ready && NavigationMesh3d.live.length == 1, "another is built");
		level.dispose();
		check(!again.ready, "it isn't ready once its node is disposed");
		frame();
		check(NavigationMesh3d.live.length == 0, "it is disposed with its node");
	}

	static function waiting():Void {
		var level = start();
		solid(level, new BoxShape(16, 1, 12), 0, -.5, 0);
		var late = new LateShape(.5, 3, 12);
		solid(level, late, 0, 1.5, 0);
		var mesh = navigation(level);
		frame();
		check(!mesh.ready
			&& !mesh.failed
			&& !mesh.findPath(new Vector3(-5, 0, 0), new Vector3(5, 0, 0), path), "a build waits for a shape that loads");
		late.loading = false;
		frame();
		check(mesh.ready && !crosses(mesh), "it is built once the shape is loaded");
	}

	// A body follows its path around a wall and up stairs of steps it climbs.
	static function followed():Void {
		var level = start();
		solid(level, new BoxShape(16, 1, 12), 0, -.5, 0);
		solid(level, new BoxShape(.5, 3, 9), -2, 1.5, -1.5);
		for (i in 0...5)
			solid(level, new BoxShape(.75, .35 * (i + 1), 4), 1 + .75 * i, .35 * (i + 1) / 2, 0);
		solid(level, new BoxShape(3.6, 1.75, 4), 6.2, .875, 0);
		var mesh = navigation(level);
		var body = Collision3dTests.scene.world.root.add(new Body3d(new CapsuleShape3d(.4, 1.8)));
		body.transform.position.set(-6, .95, 0);
		body.gravity = 20;
		body.stepHeight = .4;
		var end = new Vector3(6, 1.75, 0);
		check(mesh.findPath(body.transform.position, end, path)
			&& path.reachesEnd
			&& path.cornerCount > 3, 'a path around the wall and up the stairs');
		var corner = new Vector3(), next = 1, steps = 0;
		while (next < path.cornerCount && steps++ < 600) {
			path.getCorner(next, corner);
			var dx = corner.x - body.transform.position.x,
				dz = corner.z - body.transform.position.z;
			var distance = Math.sqrt(dx * dx + dz * dz);
			if (distance < .08) {
				next++;
				continue;
			}
			body.velocity.x = 4 * dx / distance;
			body.velocity.z = 4 * dz / distance;
			Collision3dTests.step();
		}
		var p = body.transform.position;
		check(next == path.cornerCount && Math.abs(p.x - 6) < .2 && Math.abs(p.z) < .2, 'the body reaches the end in $steps steps: ${p.x} ${p.y} ${p.z}');
		check(Math.abs(p.y - 1.75 - .9) < .1, 'on top of the stairs: ${p.y}');
	}

	static function main():Void
		Recast.loadAsync(() -> {
			shapes();
			sources();
			waiting();
			followed();
			var report = haxe.Json.stringify({passed: true, checks: checks});
			#if js
			js.Syntax.code("console.log({0})", report);
			#else
			Sys.println(report);
			#end
		}, null, "libs/recast/wasm/recast.wasm");
}

/** Represents a box whose triangles are still to come, as a mesh's while it loads. */
@:access(helix.gyre)
class LateShape extends BoxShape {
	/** Gets or sets a value indicating whether it is loading. */
	public var loading = true;

	override function isLoading():Bool
		return loading;
}
