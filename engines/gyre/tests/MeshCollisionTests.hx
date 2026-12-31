import helix.formats.gltf.GltfExtras;
import Collision3dTests.Scene3d;
import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.geometry.Ray3d;
import helix.gyre.Body3d;
import helix.gyre.BodyShape3d;
import helix.gyre.BoxShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.Collider3d;
import helix.gyre.MeshShape3d;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.SphereShape;
import helix.gyre.collision.Colliders3d;
import helix.gyre.collision.MeshTree3d;
import helix.math.Quaternion;
import helix.math.Trig;

/** Checks Gyre's collision against a mesh's triangles (`MeshShape3d`, `Model3d.createMeshColliders`) over the renderer tests' fakes:
	bodies standing on a floor, at rest until something changes, sliding along a wall, on slopes under and over their `maxSlope` and one a rounding steeper, climbing a
	step and stairs at a walk's speed, walking over a wall that leans by a rounding, not passing through a
	thin wall at speed, moved with a moving and a turning mesh, on a scaled one; one tree for a shared shape; the queries; a shared
	shape's size edited; a shape whose mesh arrives later; the colliders of a glTF file's parts, marked and not; and a level's world at
	random, whose bodies' places are the same to the bit on every target. */
@:access(helix.gyre)
@:access(helix.gyre.collision)
@:access(SceneLayer2dTests)
@:access(RendererTests)
@:access(Collision3dTests)
class MeshCollisionTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static inline final STEP = 1 / 60;

	static var scene:Scene3d;

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	static function checkNear(value:Float, wanted:Float, message:String, tolerance = 1e-6):Void
		check(near(value, wanted, tolerance), '$message: $value, not $wanted');

	static function start():Void {
		Collision3dTests.start();
		scene = Collision3dTests.scene;
	}

	static function step(count = 1):Void
		for (_ in 0...count)
			Colliders3d.step(scene, STEP, false);

	// A mesh of triangles, each nine numbers.
	static function meshOf(corners:Array<Float>):ResourceHandle<MeshData> {
		var mesh = new MeshData();
		mesh.positions = corners;
		return SceneLayer2dTests.app.resources.createMeshData(mesh);
	}

	// A quad of four corners, as two triangles.
	static function quad(a:Array<Float>, b:Array<Float>, c:Array<Float>, d:Array<Float>):Array<Float>
		return a.concat(b).concat(c).concat(a).concat(c).concat(d);

	// A floor of cells across x and z from -half to half, each two triangles, its height at each corner from a function.
	static function grid(half:Float, cells:Int, height:(Float, Float) -> Float):Array<Float> {
		var out = [], size = 2 * half / cells;
		for (i in 0...cells)
			for (k in 0...cells) {
				var x0 = -half + i * size, z0 = -half + k * size, x1 = x0 + size, z1 = z0 + size;
				out = out.concat(quad([x0, height(x0, z0), z0], [x0, height(x0, z1), z1], [x1, height(x1, z1), z1], [x1, height(x1, z0), z0]));
			}
		return out;
	}

	static function flat(_:Float, _:Float):Float
		return 0;

	static function level(corners:Array<Float>):Collider3d
		return scene.world.root.add(new Collider3d(new MeshShape3d(meshOf(corners))));

	static function body(shape:BodyShape3d, x:Float, y:Float, z:Float, gravity = 20.):Body3d {
		var body = scene.world.root.add(new Body3d(shape));
		body.transform.position.set(x, y, z);
		body.gravity = gravity;
		return body;
	}

	static function x(b:Body3d):Float
		return b.transform.position.x;

	static function y(b:Body3d):Float
		return b.transform.position.y;

	static function z(b:Body3d):Float
		return b.transform.position.z;

	static final SHAPES:Array<BodyShape3d> = [new BoxShape(1, 1, 1), new SphereShape(.5), new CapsuleShape3d(.4, 1.8)];

	static function below(shape:BodyShape3d):Float
		return Std.isOfType(shape, BoxShape) ? .5 : Std.isOfType(shape, SphereShape) ? .5 : .9;

	// Each shape falls onto a floor of triangles and stands on it, and walks across its seams on it.
	static function standing():Void {
		for (shape in SHAPES) {
			start();
			level(grid(10, 8, flat));
			var b = body(shape, .3, 4, .2);
			step(120);
			check(b.grounded && b.velocity.y == 0, '$shape: grounded on the floor');
			checkNear(y(b), below(shape), '$shape: rests on the floor', .01);
			b.velocity.x = 4;
			b.velocity.z = 2.5;
			var fell = false;
			for (_ in 0...90) {
				step();
				fell = fell || !b.grounded || !near(y(b), below(shape), .01);
			}
			check(!fell, '$shape: walks across the floor\'s seams without leaving it');
			check(x(b) > 5.5, '$shape: walked along x: ${x(b)}');
		}
	}

	// A body at rest isn't moved again (Colliders3d.rest) until it, its velocity or what is around it changes, and touches what it did.
	static function resting():Void {
		var changes:Array<{what:String, change:Body3d->Void, holds:Body3d->Bool}> = [
			{what: "a velocity across", change: b -> b.velocity.x = 3, holds: b -> x(b) > .04},
			{what: "a jump", change: b -> b.velocity.y = 5, holds: b -> y(b) > .95 && !b.grounded},
			{what: "another place", change: b -> b.transform.position.y = 3, holds: b -> y(b) < 3 && !b.grounded},
			{what: "a place inside the ground", change: b -> b.transform.position.y = .85, holds: b -> near(y(b), .9, .01)},
			{what: "another size", change: b -> (cast b.shape : CapsuleShape3d).height = 2.2, holds: b -> near(y(b), 1.1, .01)},
			{what: "a smaller scale", change: b -> b.transform.scale.y = .5, holds: b -> y(b) < .9 && !b.grounded},
			{what: "gravity upward", change: b -> b.gravity = -20, holds: b -> y(b) > .901 && !b.grounded}
		];
		for (one in changes) {
			start();
			level(grid(4, 4, flat));
			var b = body(new CapsuleShape3d(.35, 1.8), 0, 1, 0);
			step(60);
			check(b.rests && b.ranResting == Colliders3d.stepIndex, "a standing body rests");
			check(b.grounded && b.blockedY == -1 && b.airTime == 0, "it is on the ground");
			var place = y(b);
			step(40);
			check(y(b) == place, "it stays where it is, to the bit");
			one.change(b);
			step(2);
			check(one.holds(b), 'it moves again after ${one.what} (${b.transform.position})');
		}
		// On a slope it stands on until its limit is under the slope.
		start();
		level(grid(6, 6, (x, z) -> x * .4));
		var b = body(new CapsuleShape3d(.35, 1.8), 0, 1.2, 0);
		step(60);
		check(b.rests, "it rests on a slope");
		b.maxSlope = .2;
		step(20);
		check(x(b) < -.1, 'it slides down once the slope is too steep for it (${x(b)})');
		// Its touches: the ground's continues, and a trigger's and a body's are found while it rests.
		start();
		var ground = level(grid(6, 6, flat));
		var b = body(new CapsuleShape3d(.35, 1.8), 0, 1, 0);
		var entered:Array<Collider3d> = [], left:Array<Collider3d> = [];
		b.onEnter = other -> entered.push(other);
		b.onExit = other -> left.push(other);
		step(60);
		check(b.rests && entered.length == 1 && entered[0] == ground && left.length == 0, "it touches the ground once as it rests");
		var trigger = scene.world.root.add(new Collider3d(new BoxShape(1, 1, 1)));
		trigger.isTrigger = true;
		trigger.transform.position.set(0, .5, 0);
		step(12);
		check(b.rests && entered.length == 2 && entered[1] == trigger && left.length == 0, "a trigger placed on it is touched");
		trigger.transform.position.x = 5;
		step(2);
		check(left.length == 1 && left[0] == trigger, "until it is moved away");
		var other = body(new CapsuleShape3d(.35, 1.8), .3, .9, 0);
		step(12);
		check(entered.length == 3 && entered[2] == other && b.rests, "another body is touched");
		check(x(b) == 0, "which doesn't move one that isn't pushable");
		b.pushable = true;
		step(12);
		check(x(b) < -.3, 'and pushes one that is (${x(b)})');
		check(left.length == 2 && left[1] == other, "until they are apart");
	}

	static function down(x:Float, y:Float, z:Float):Ray3d {
		var ray = new Ray3d();
		ray.origin.set(x, y, z);
		ray.direction.set(0, -1, 0);
		return ray;
	}

	// The bodies and the other colliders are listed apart, and each query reaches both.
	static function listed():Void {
		start();
		var ground = level(grid(4, 4, flat));
		var b = body(new CapsuleShape3d(.35, 1.8), 0, .9, 0);
		step(20);
		var found = scene.world.findColliders(0, .3, 0, .5);
		check(found.length == 2 && found.contains(ground) && found.contains(b), 'a sphere reaches the ground and the body (${found.length})');
		var hit = scene.world.castRay(down(0, 5, 0), 10);
		check(hit != null && hit.collider == b && near(hit.point.y, 1.8, .01), "a ray meets the body first");
		hit = scene.world.castRay(down(1.3, 5, .3), 10);
		check(hit != null && hit.collider == ground, "and the ground beside it");
	}

	// A body at rest reuses the triangles it found, until what is solid around it changes in any way.
	static function reused():Void {
		var changes:Array<{what:String, change:(ground:Collider3d, body:Body3d) -> Void}> = [
			{what: "disabled", change: (ground, _) -> ground.enabled = false},
			{what: "disposed", change: (ground, _) -> ground.dispose()},
			{what: "removed", change: (ground, _) -> scene.world.root.remove(ground)},
			{what: "a trigger", change: (ground, _) -> ground.isTrigger = true},
			{what: "of another group", change: (ground, _) -> ground.group = 2},
			{what: "of another mask", change: (ground, _) -> ground.mask = 2},
			{what: "lowered", change: (ground, _) -> ground.transform.position.y = -9},
			{what: "of another shape", change: (ground, _) -> ground.shape = new MeshShape3d(meshOf(quad([20, 0, 0], [21, 0, 0], [21, 0, 1], [20, 0, 1])))},
			{what: "not in the body's mask", change: (_, body) -> body.mask = 2}
		];
		for (one in changes) {
			start();
			var ground = level(grid(4, 4, flat));
			var b = body(new CapsuleShape3d(.35, 1.8), 0, .9, 0);
			b.mask = 1;
			step(30);
			check(b.grounded, "a body rests on the ground");
			one.change(ground, b);
			step(20);
			check(y(b) < .5, 'it descends once the ground is ${one.what} (${y(b)})');
		}
		// Solid again, and a solid added, a mesh and a box.
		start();
		var ground = level(grid(4, 4, flat));
		ground.isTrigger = true;
		var b = body(new CapsuleShape3d(.35, 1.8), 0, 2, 0);
		step(3);
		ground.isTrigger = false;
		step(60);
		check(b.grounded && near(y(b), .9, .01), "it lands on ground that is solid again");
		for (mesh in [true, false]) {
			b.transform.position.set(0, .9, 0);
			step(5);
			var wall = mesh ? level(quad([.5, 0, -2], [.5, 3, -2], [.5, 3, 2], [.5, 0, 2])) : scene.world.root.add(new Collider3d(new BoxShape(.2, 3, 4)));
			if (!mesh)
				wall.transform.position.set(.6, 1.5, 0);
			for (_ in 0...30) {
				b.velocity.x = 3;
				step();
			}
			check(near(x(b), .15, .01) && b.blockedX == 1, 'a wall added beside it stops it (${x(b)})');
			wall.dispose();
			for (_ in 0...10) {
				b.velocity.x = 3;
				step();
			}
			check(x(b) > .6, "and doesn't once it is removed");
		}
		// One that moves each step.
		b.transform.position.set(0, .9, 0);
		b.velocity.set(0, 0, 0);
		var lift = scene.world.root.add(new Collider3d(new BoxShape(2, .2, 2)));
		lift.transform.position.set(0, -.2, 0);
		step(5);
		for (_ in 0...60) {
			lift.transform.position.y += .01;
			step();
		}
		check(near(y(b), .9 + .5, .02), 'a solid that rises raises it (${y(b)})');
	}

	// A body slides along a wall of two triangles: stopped across it, moving along it.
	static function walls():Void {
		for (shape in SHAPES) {
			start();
			level(grid(10, 4, flat).concat(quad([2, 0, -10], [2, 3, -10], [2, 3, 10], [2, 0, 10])));
			var b = body(shape, 0, below(shape), 0);
			step(5);
			for (_ in 0...60) {
				b.velocity.x = 5;
				b.velocity.z = 3;
				step();
			}
			var half = Std.isOfType(shape, BoxShape) ? .5 : Std.isOfType(shape, SphereShape) ? .5 : .4;
			checkNear(x(b), 2 - half, '$shape: stopped by the wall', .01);
			check(z(b) > 2.9 && b.blockedX == 1, '$shape: slides along the wall: z ${z(b)}, blockedX ${b.blockedX}');
		}
	}

	// A body stands still on a slope under its maxSlope, walks up it, and slides down one over it.
	static function slopes():Void {
		for (shape in SHAPES) {
			start();
			// 30 degrees up toward +x.
			var rise = Math.tan(Math.PI / 6);
			level(grid(10, 6, (x, _) -> x * rise));
			var b = body(shape, 0, 3, 0);
			step(120);
			var x0 = x(b);
			step(60);
			check(b.grounded && near(x(b), x0, .01), '$shape: stands still on a 30 degree slope: ${x(b)} from $x0');
			b.velocity.x = 3;
			step(60);
			check(b.grounded && x(b) > x0 + 2 && y(b) > 1, '$shape: walks up the slope: ${x(b)}, ${y(b)}');
			start();
			// 60 degrees.
			var steep = Math.tan(Math.PI / 3);
			level(grid(10, 6, (x, _) -> x * steep));
			var c = body(shape, 1, 4, 0);
			step(30);
			var x1 = x(c);
			step(60);
			check(!c.grounded && x(c) < x1 - .2, '$shape: slides down a 60 degree slope: ${x(c)} from $x1, grounded ${c.grounded}');
		}
	}

	// A walk over a floor of small triangles: on it in every step, and off it past its edge, on a slope too steep since, and once the
	// floor is disabled.
	static function walking():Void {
		for (shape in SHAPES) {
			start();
			level(grid(4, 16, flat));
			var b = body(shape, -3, below(shape), .1);
			step(5);
			var grounded = true, highest = -1e9, lowest = 1e9;
			for (_ in 0...120) {
				b.velocity.x = 3;
				step();
				grounded = grounded && b.grounded && b.touched.length == 1;
				highest = Math.max(highest, y(b));
				lowest = Math.min(lowest, y(b));
			}
			check(grounded && highest - lowest < 1e-6, '$shape: a walk over triangles stays on them: $lowest to $highest');
			var held = false;
			for (_ in 0...60) {
				b.velocity.x = 3;
				step();
				held = held || b.grounded && x(b) > 4.6;
				// A round one descends around the edge.
				var past = x(b) - 4, radius = shape == SHAPES[1] ? .5 : .4;
				if (shape != SHAPES[0] && past > .1 && past < radius)
					held = held || b.grounded && y(b) > below(shape) - radius + Math.sqrt(radius * radius - past * past) + .01;
			}
			check(!held && !b.grounded && y(b) < -1, '$shape: a walk past the floor\'s edge falls: ${x(b)}, ${y(b)}');
			start();
			level(grid(4, 16, flat));
			b = body(shape, -3, below(shape), .1);
			var stayed = false;
			for (_ in 0...20) {
				step(20);
				b.velocity.x = .5;
				step(2);
				b.transform.position.y += .3;
				b.velocity.x = .5;
				step();
				stayed = stayed || b.grounded;
				b.velocity.x = 0;
			}
			check(!stayed, '$shape: one raised off the floor isn\'t on it');
			start();
			var rise = Math.tan(Math.PI / 6);
			var slope = level(grid(10, 2, (x, _) -> x * rise));
			b = body(shape, 0, 3, .1);
			step(120);
			for (_ in 0...6) {
				b.velocity.x = -1;
				step();
			}
			check(b.grounded, '$shape: walks down a slope');
			b.maxSlope = Math.PI / 9;
			b.velocity.x = -1;
			step();
			check(!b.grounded, '$shape: a slope steeper than maxSlope since isn\'t ground');
			b.maxSlope = Math.PI / 4;
			step(60);
			b.velocity.x = -1;
			step(3);
			slope.enabled = false;
			b.velocity.x = -1;
			step();
			check(!b.grounded, '$shape: a floor disabled under a walk isn\'t ground');
		}
	}

	// A step of triangles: climbed to the body's stepHeight, a wall above it.
	static function steps():Void {
		for (shape in SHAPES)
			for (height in [.1, .4]) {
				start();
				var top = .25;
				level(grid(10, 4,
					flat).concat(quad([1, top, -3], [1, top, 3], [4, top, 3], [4, top, -3])).concat(quad([1, 0, -3], [1, top, -3], [1, top, 3], [1, 0, 3])));
				var b = body(shape, -1, below(shape), 0);
				b.stepHeight = height;
				step(5);
				for (_ in 0...60) {
					b.velocity.x = 3;
					step();
				}
				if (height > top)
					check(b.grounded && near(y(b), top + below(shape), .02) && x(b) > 1.5,
						'$shape: climbs a step of $top with stepHeight $height: ${x(b)}, ${y(b)}');
				else
					check(x(b) < 1 && near(y(b), below(shape), .02), '$shape: stopped by a step of $top with stepHeight $height: ${x(b)}');
			}
	}

	// Stairs of triangles, each step shallower than a round bottom's radius: a body climbs them at its walk's speed, rather than its
	// radius across at each step.
	static function stairs():Void {
		for (shape in SHAPES) {
			start();
			var rise = .1875, x0 = 1., count = 16;
			var corners = grid(10, 4, flat);
			for (i in 0...count) {
				var a = x0 + i * rise, top = (i + 1) * rise;
				corners = corners.concat(quad([a, top - rise, -2], [a, top, -2], [a, top, 2], [a, top - rise, 2]));
				corners = corners.concat(quad([a, top, -2], [a, top, 2], [a + rise, top, 2], [a + rise, top, -2]));
			}
			var end = x0 + count * rise, height = count * rise;
			corners = corners.concat(quad([end, height, -2], [end, height, 2], [end + 6, height, 2], [end + 6, height, -2]));
			level(corners);
			var b = body(shape, -1, below(shape), 0);
			b.stepHeight = .4;
			step(5);
			var frames = 0, fastest = 0., last = x(b);
			while (x(b) < end && frames < 300) {
				b.velocity.x = 4.2;
				step();
				frames++;
				fastest = Math.max(fastest, (x(b) - last) / STEP);
				last = x(b);
			}
			check(x(b) >= end && near(y(b), height + below(shape), .05), '$shape: climbs the stairs: ${x(b)}, ${y(b)}');
			// From x -1 to the stairs' top at most a quarter faster than its walk.
			check(frames * STEP * 4.2 * 1.25 >= end + 1, '$shape: at about its walk\'s speed, in ${frames} steps');
			check(fastest < 4.2 * 2.5, '$shape: never much faster than its walk: $fastest');
		}
	}

	// A wall whose normal leans out of upright by a rounding, as a mesh's 32-bit corners leave it, is upright: a body standing above its
	// top, its middle at the wall's plane, isn't inside it, and walks over it.
	static function leaningWall():Void {
		for (shape in SHAPES) {
			start();
			// The floor at 0 up to the wall, and 3.5 cm higher past it; the wall under the higher floor's edge, its foot a rounding back.
			var corners = quad([-4, 0, -2], [-4, 0, 2], [0, 0, 2], [0, 0, -2]).concat(quad([0, .035, -2], [0, .035, 2], [4, .035, 2], [4, .035, -2]));
			corners = corners.concat(quad([0, -1, -2], [0, -1, 2], [2.5e-9, 0, 2], [2.5e-9, 0, -2]));
			level(corners);
			var b = body(shape, -.5, below(shape) + .04, 0);
			b.stepHeight = .4;
			step(10);
			for (_ in 0...60) {
				b.velocity.x = 3;
				step();
			}
			check(x(b) > 2 && near(y(b), .035 + below(shape), .02), '$shape: walks onto the higher floor over the wall: ${x(b)}, ${y(b)}');
		}
	}

	// A slope as steep as maxSlope, its normal rounded as a mesh's 32-bit corners round it, is ground.
	static function roundedSlope():Void {
		for (shape in SHAPES) {
			start();
			var rise = 1 + 1e-6;
			level(grid(10, 6, (x, _) -> x * rise));
			var b = body(shape, 0, 3, 0);
			step(120);
			var x0 = x(b);
			step(60);
			check(b.grounded && near(x(b), x0, .01), '$shape: stands on a 45 degree slope a rounding steeper: ${x(b)} from $x0');
		}
	}

	// A fast body doesn't pass through a thin wall of two triangles.
	static function speeds():Void {
		for (shape in SHAPES)
			for (speed in [60., 600., 6000.]) {
				start();
				level(quad([5, -10, -10], [5, 10, -10], [5, 10, 10], [5, -10, 10]));
				var b = body(shape, 0, 0, 0, 0);
				b.velocity.x = speed;
				step(10);
				check(x(b) < 5, '$shape at $speed: doesn\'t pass through a thin wall: ${x(b)}');
			}
	}

	// A body stands on a mesh collider that moves, turns and is scaled.
	static function moving():Void {
		for (shape in SHAPES) {
			start();
			var platform = level(quad([-2, 0, -2], [-2, 0, 2], [2, 0, 2], [2, 0, -2]));
			var b = body(shape, .5, 1, 0);
			step(60);
			check(b.grounded, '$shape: on the platform');
			for (_ in 0...60) {
				platform.transform.position.x += .05;
				platform.transform.position.y += .01;
				step();
			}
			checkNear(x(b), 3.5, '$shape: moved with it along x', .02);
			checkNear(y(b), .6 + below(shape), '$shape: moved up with it', .02);
			check(b.grounded && b.floor == platform, '$shape: stands on the moving platform');
			// Turned a quarter about y, around its node: the body moves around with it.
			start();
			platform = level(quad([-3, 0, -3], [-3, 0, 3], [3, 0, 3], [3, 0, -3]));
			var c = body(shape, 1.5, 1, 0);
			step(60);
			for (i in 1...91) {
				Quaternion.fromAxisAngle(0, 1, 0, i * Math.PI / 180, platform.transform.rotation);
				step();
			}
			checkNear(Math.sqrt(x(c) * x(c) + z(c) * z(c)), 1.5, '$shape: stays as far from the turn\'s axis', .03);
			checkNear(z(c), -1.5, '$shape: moved a quarter around with it', .05);
			check(c.grounded, '$shape: stands on the turning platform');
		}
		// Scaled: a floor of 1 scaled by 3 across supports a body at 2.5, and a floor not scaled doesn't.
		for (scale in [1., 3.]) {
			start();
			var floor = level(quad([-1, 0, -1], [-1, 0, 1], [1, 0, 1], [1, 0, -1]));
			floor.transform.scale.set(scale, 1, scale);
			var b = body(new CapsuleShape3d(.4, 1.8), 2.5, 2, 0);
			step(60);
			check(scale > 1 ? b.grounded && near(y(b), .9, .01) : y(b) < -1, 'a floor scaled by $scale: ${y(b)}');
		}
	}

	// One shape shared by many colliders reads its mesh's triangles once, and each collider stops a body.
	static function shared():Void {
		start();
		var builds = MeshTree3d.builds;
		var shape = new MeshShape3d(meshOf(quad([-1, 0, -1], [-1, 0, 1], [1, 0, 1], [1, 0, -1])));
		var bodies = [];
		for (i in 0...10) {
			scene.world.root.add(new Collider3d(shape)).transform.position.set(i * 3, i * .5, 0);
			bodies.push(body(new SphereShape(.5), i * 3, 3 + i * .5, 0));
		}
		step(90);
		check(MeshTree3d.builds == builds + 1, 'one tree for ten colliders: ${MeshTree3d.builds - builds}');
		for (i in 0...10)
			check(bodies[i].grounded && near(y(bodies[i]), i * .5 + .5, .01), 'collider $i stops its body: ${y(bodies[i])}');
		// Another handle: the tree read again, and the colliders follow it.
		shape.meshHandle = meshOf(quad([-1, 1, -1], [-1, 1, 1], [1, 1, 1], [1, 1, -1]));
		for (b in bodies)
			b.transform.position.y += 2;
		step(90);
		check(MeshTree3d.builds == builds + 2, 'another handle read once: ${MeshTree3d.builds - builds}');
		for (i in 0...10)
			checkNear(y(bodies[i]), i * .5 + 1.5, 'collider $i follows its shape\'s new mesh', .01);
	}

	// A ray and a sphere meet the triangles, and report the collider.
	static function queries():Void {
		start();
		var floor = level(grid(5, 4, flat));
		floor.transform.position.set(0, 1, 0);
		var wall = level(quad([3, 0, -5], [3, 4, -5], [3, 4, 5], [3, 0, 5]));
		step();
		var hit = scene.world.castRay(new Ray3d().set(.3, 6, .2, 0, -1, 0), 100, -1, null);
		check(hit != null && hit.collider == floor, "a ray down meets the floor");
		checkNear(hit.distance, 5, "at its height", 1e-9);
		checkNear(hit.normal.y, 1, "facing up", 1e-9);
		hit = scene.world.castRay(new Ray3d().set(0, 2, 0, 1, 0, 0), 100, -1, null);
		check(hit != null && hit.collider == wall && near(hit.distance, 3, 1e-9) && near(hit.normal.x, -1, 1e-9), "a ray across meets the wall");
		check(scene.world.castRay(new Ray3d().set(0, 2, 0, 1, 0, 0), 2.9, -1, null) == null, "a ray short of the wall doesn't");
		check(scene.world.castRay(new Ray3d().set(0, 2, 0, 0, 1, 0), 100, -1, null) == null, "a ray up doesn't meet anything");
		var found = scene.world.findColliders(0, 1.3, 0, .5, -1, null);
		check(found.length == 1 && found[0] == floor, "a sphere touching the floor returns it");
		check(scene.world.findColliders(0, 1.3, 0, .2, -1, null).length == 0, "a sphere above it doesn't");
		check(scene.world.findColliders(2.9, 2, 0, .2, -1, null).indexOf(wall) >= 0, "a sphere at the wall returns it");
	}

	// A shape shared by colliders, its size edited: each collider follows.
	static function edited():Void {
		start();
		var box = new BoxShape(2, 1, 2);
		var bodies = [];
		for (i in 0...3) {
			scene.world.root.add(new Collider3d(box)).transform.position.set(i * 4, 0, 0);
			bodies.push(body(new SphereShape(.5), i * 4, 3, 0));
		}
		step(90);
		for (b in bodies)
			checkNear(y(b), 1, "on the shared box", .01);
		box.height = 3;
		step(30);
		for (b in bodies)
			checkNear(y(b), 2, "on the shared box set taller", .01);
		var ball = new SphereShape(1);
		var trigger = scene.world.root.add(new Collider3d(ball));
		trigger.isTrigger = true;
		trigger.transform.position.set(20, 0, 0);
		step();
		check(scene.world.findColliders(21.5, 0, 0, .1, -1, null).length == 0, "a sphere of 1 doesn't reach 1.5");
		ball.radius = 2;
		step();
		check(scene.world.findColliders(21.5, 0, 0, .1, -1, null).indexOf(trigger) >= 0, "set larger, it does");
	}

	// A shape without a mesh yet isn't tested, and collides once it has one.
	static function later():Void {
		start();
		var shape = new MeshShape3d(ResourceHandle.none);
		scene.world.root.add(new Collider3d(shape));
		var b = body(new SphereShape(.5), 0, 0, 0, 0);
		step(5);
		check(scene.world.castRay(new Ray3d().set(.8, 5, .8, 0, -1, 0), 100, -1, null) == null, "a shape without a mesh isn't met");
		b.transform.position.y = 3;
		shape.meshHandle = meshOf(quad([-1, 0, -1], [-1, 0, 1], [1, 0, 1], [1, 0, -1]));
		b.gravity = 20;
		step(90);
		check(b.grounded && near(y(b), .5, .01), 'once its mesh is set, it stops a body: ${y(b)}');
	}

	// A glTF file of named parts, each a quad at its own height, embedded.
	static function gltf(parts:Array<{
		node:String,
		mesh:String,
		y:Float,
		?nodeExtras:String,
		?meshExtras:String,
		?materialExtras:String
	}>):Bytes {
		var data = new haxe.io.BytesOutput();
		for (part in parts)
			for (corner in [[-2, part.y, -2], [-2, part.y, 2], [2, part.y, 2], [2, part.y, -2]])
				for (v in corner)
					data.writeFloat(v);
		for (_ in parts)
			for (i in [0, 1, 2, 0, 2, 3])
				data.writeUInt16(i);
		var bytes = data.getBytes();
		var indexStart = parts.length * 48;
		var accessors = [], meshes = [], nodes = [], materials = [];
		for (i in 0...parts.length) {
			var part = parts[i];
			accessors.push('{"bufferView":0,"byteOffset":${i * 48},"componentType":5126,"count":4,"type":"VEC3","min":[-2,${part.y},-2],"max":[2,${part.y},2]}');
			accessors.push('{"bufferView":1,"byteOffset":${i * 12},"componentType":5123,"count":6,"type":"SCALAR"}');
			var material = "";
			if (part.materialExtras != null) {
				material = ',"material":${materials.length}';
				materials.push('{"extras":${part.materialExtras}}');
			}
			var meshExtras = part.meshExtras != null ? ',"extras":${part.meshExtras}' : "";
			var nodeExtras = part.nodeExtras != null ? ',"extras":${part.nodeExtras}' : "";
			meshes.push('{"name":"${part.mesh}","primitives":[{"attributes":{"POSITION":${i * 2}},"indices":${i * 2 + 1}$material}]$meshExtras}');
			nodes.push('{"name":"${part.node}","mesh":$i$nodeExtras}');
		}
		var json = '{"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[${[for (i in 0...parts.length) i].join(",")}]}],'
			+ '"nodes":[${nodes.join(",")}],"meshes":[${meshes.join(",")}],"materials":[${materials.join(",")}],"accessors":[${accessors.join(",")}],'
			+ '"bufferViews":[{"buffer":0,"byteOffset":0,"byteLength":$indexStart},{"buffer":0,"byteOffset":$indexStart,"byteLength":${parts.length * 12}}],'
			+ '"buffers":[{"byteLength":${bytes.length},"uri":"data:application/octet-stream;base64,${haxe.crypto.Base64.encode(bytes)}"}]}';
		return Bytes.ofString(json);
	}

	// The colliders of a model's parts: every part's, or only the marked parts' when any is.
	static function modelColliders():Void {
		start();
		var files = RendererTests.files.files;
		files.set("plain.gltf", gltf([
			{node: "Ground", mesh: "GroundMesh", y: 0},
			{node: "Roof", mesh: "RoofMesh", y: 4}
		]));
		files.set("marked.gltf", gltf([
			{node: "Ground", mesh: "GroundMesh", y: 0},
			{node: "Ramp-col", mesh: "RampMesh", y: 1},
			{node: "Barrier", mesh: "Barrier-colonly", y: 2},
			{node: "Scaffold-noimp", mesh: "ScaffoldMesh", y: 3},
			{node: "", mesh: "Gone-noimp", y: 3.5},
			{node: "SpawnZone-hidden", mesh: "SpawnMesh", y: 5}
		]));
		var plain = SceneLayer2dTests.app.resources.loadModelData("plain.gltf");
		var marked = SceneLayer2dTests.app.resources.loadModelData("marked.gltf");
		for (_ in 0...8)
			SceneLayer2dTests.frame();
		check(plain.ready && marked.ready, "the files are loaded");
		var model = scene.world.root.add(new Model3d(plain));
		var colliders = model.createMeshColliders();
		check(colliders.length == 2 && colliders[0].name == "Ground" && colliders[1].name == "Roof", "a collider for each mesh of a file without marks");
		var out = colliders.copy();
		check(new Model3d().createMeshColliders(out) == out && out.length == 0, "an array provided is emptied and returned");
		check(colliders[0].parent == model
			&& Std.isOfType(colliders[0].shape, MeshShape3d), "each a child of the model, of a mesh's shape");
		check(model.meshes[0].visible && model.meshes[1].visible, "the parts are drawn");
		model.transform.position.set(10, 0, 0);
		var b = body(new SphereShape(.5), 10, 2, 0);
		step(90);
		check(b.grounded && near(y(b), .5, .01), 'the ground\'s collider moves with the model: ${y(b)}');
		helix.gyre.Performance.begin();
		// The ground moved, so the body at rest searches again.
		model.transform.position.x += .01;
		step();
		var p = helix.gyre.Performance.counting;
		check(helix.gyre.Performance.stepBodies >= 1
			&& helix.gyre.Performance.stepColliders >= 3
			&& p.triangleTestCount > 0
			&& p.colliderTestCount > 0,
			'a step\'s bodies, colliders and tests counted: ${helix.gyre.Performance.stepBodies}, ${p.colliderTestCount}, ${p.triangleTestCount}');
		var markedModel = scene.world.root.add(new Model3d(marked));
		var markedColliders = markedModel.createMeshColliders();
		check(markedColliders.length == 2 && markedColliders[0].name == "Ramp-col" && markedColliders[1].name == "Barrier",
			'only the marked parts have colliders: ${[for (c in markedColliders) c.name]}');
		var names = [for (part in markedModel.meshes) part.name];
		check(names.join(",") == "Ground,Ramp-col,Barrier,SpawnZone-hidden", 'the -noimp parts aren\'t created, and each part has its name: $names');
		check(model.meshes[0].name == "Ground" && model.meshes[1].name == "Roof", "a part is named for its node");
		check(markedModel.meshes[0].visible && markedModel.meshes[1].visible && !markedModel.meshes[2].visible, "a -colonly part isn't drawn");
		check(!markedModel.meshes[3].visible, "a -hidden part isn't drawn");
		var c = body(new SphereShape(.5), 0, 4, 0);
		step(90);
		check(c.grounded && near(y(c), 2.5, .01), 'a body rests on the -colonly part: ${y(c)}');
		var again = scene.world.root.add(new Model3d(marked)).createMeshColliders();
		check(again[0].shape == markedColliders[0].shape
			&& again[1].shape == markedColliders[1].shape, "models of the same data share the shapes");
		check([for (mesh in markedModel.meshes) mesh.hasCollider].join(",") == "false,true,true,false",
			"only the marked meshes have colliders when any is marked");
		var ground = markedModel.meshes[0].createCollider();
		check(ground != null && ground.name == "Ground" && ground.parent == markedModel, "a mesh without the mark creates its collider when called");

		// The same marks as custom properties, a node's read before its mesh's, and nav meshes.
		files.set("extras.gltf", gltf([
			{
				node: "Ground",
				mesh: "GroundMesh",
				y: 0,
				nodeExtras: '{"footsteps":"grass"}',
				materialExtras: '"mud"'
			},
			{
				node: "Ramp",
				mesh: "RampMesh",
				y: 1,
				meshExtras: '{"collider":true}'
			},
			{
				node: "Barrier",
				mesh: "BarrierMesh",
				y: 2,
				nodeExtras: '{"collider":1,"visible":false}'
			},
			{
				node: "Scaffold",
				mesh: "ScaffoldMesh",
				y: 3,
				nodeExtras: '{"import":false}'
			},
			{
				node: "Spawn",
				mesh: "SpawnMesh",
				y: 5,
				meshExtras: '{"visible":false}'
			},
			{
				node: "Shown",
				mesh: "ShownMesh",
				y: 6,
				nodeExtras: '{"visible":true}',
				meshExtras: '{"visible":false,"tint":[1,0,0]}'
			},
			{
				node: "Walk",
				mesh: "WalkMesh",
				y: 7,
				meshExtras: '{"navmesh":true}'
			},
			{node: "Path-navmesh", mesh: "PathMesh", y: 8}
		]));
		files.set("navonly.gltf", gltf([
			{node: "Floor", mesh: "FloorMesh", y: 0},
			{node: "Floor-navmesh", mesh: "NavMesh", y: 0}
		]));
		var extras = SceneLayer2dTests.app.resources.loadModelData("extras.gltf");
		var navOnly = SceneLayer2dTests.app.resources.loadModelData("navonly.gltf");
		for (_ in 0...8)
			SceneLayer2dTests.frame();
		var e = scene.world.root.add(new Model3d(extras));
		var parts = e.meshes;
		check([for (p in parts) p.name].join(",") == "Ground,Ramp,Barrier,Spawn,Shown,Walk,Path-navmesh",
			'import: false isn\'t created: ${[for (p in parts) p.name]}');
		check(parts[0].extras.getString("footsteps") == "grass"
			&& parts[1].extras.getBool("collider"), "a part's extras: its node's, or its mesh's");
		check(parts[4].extras.getBool("visible") && parts[4].extras.getFloats("tint").length == 0, "a node with extras: its own alone");
		var mud = parts[0].materialHandle.resource;
		check(mud.extras.raw == "mud"
			&& parts[1].materialHandle.resource.extras == GltfExtras.empty, "a file's material's extras, its raw text");
		check(SceneLayer2dTests.app.resources.cloneMaterial3d(parts[0].materialHandle).resource.extras == mud.extras, "a copy has the same extras");
		check(parts[0].visible && parts[1].visible && !parts[2].visible && !parts[3].visible && parts[4].visible,
			"visible: false isn't drawn; a node's visible: true over its mesh's false");
		check(!parts[0].isNavMesh && parts[5].isNavMesh && parts[6].isNavMesh && !parts[5].visible && !parts[6].visible,
			"navmesh: true and -navmesh are nav meshes, not drawn");
		var extraColliders = e.createMeshColliders();
		check([for (c in extraColliders) c.name].join(",") == "Ramp,Barrier", 'collider: true marks the colliders: ${[for (c in extraColliders) c.name]}');
		var floor = scene.world.root.add(new Model3d(navOnly)).createMeshColliders();
		check(floor.length == 1 && floor[0].name == "Floor", "without marked colliders, every mesh but the nav mesh has one");
	}

	// A level of triangles, hills at random, crossed by bodies at random: their places and velocities, the same to the bit on every
	// target, hashed.
	static inline final RECORDED = 1154122786;

	static var hash = 0x811c9dc5;

	static function add(value:Float):Void {
		var bits = haxe.io.FPHelper.doubleToI64(value);
		for (half in [bits.low, bits.high]) {
			hash ^= half;
			hash = hash * 31 | 0;
			hash ^= hash >>> 15;
		}
	}

	static function world():Void {
		start();
		var random = new helix.math.Random(7);
		var hills = [
			for (_ in 0...6) [
				random.nextFloat() * 30 - 15,
				random.nextFloat() * 30 - 15,
				random.nextFloat() * 3,
				2 + random.nextFloat() * 4
			]
		];
		function height(x:Float, z:Float):Float {
			var h = 0.;
			for (hill in hills) {
				var dx = x - hill[0], dz = z - hill[1];
				h += hill[2] * Trig.cos(Math.min(Math.sqrt(dx * dx + dz * dz) / hill[3], Math.PI / 2));
			}
			return h;
		}
		var walls = quad([-20, -1, -20], [-20, 9, -20], [-20, 9, 20],
			[-20, -1, 20]).concat(quad([20, -1, -20], [20, 9, -20], [20, 9, 20], [20, -1, 20]))
			.concat(quad([-20, -1, -20], [-20, 9, -20], [20, 9, -20], [20, -1, -20]))
			.concat(quad([-20, -1, 20], [-20, 9, 20], [20, 9, 20], [20, -1, 20]));
		var floor = level(grid(20, 24, height).concat(walls));
		Quaternion.fromAxisAngle(0, 1, 0, .3, floor.transform.rotation);
		var bodies = [];
		for (i in 0...24) {
			var b = body(i % 3 == 0 ? new SphereShape(.3 + random.nextFloat() * .4) : i % 3 == 1 ? new CapsuleShape3d(.4,
				1.2 + random.nextFloat()) : new BoxShape(.8, .6, .8),
				random.nextFloat() * 24
				- 12, 8
				+ random.nextFloat() * 4, random.nextFloat() * 24
				- 12);
			b.stepHeight = .3;
			bodies.push(b);
		}
		for (n in 0...600) {
			for (i in 0...bodies.length) {
				var b = bodies[i];
				b.velocity.x = Trig.cos(n * .01 + i) * 4;
				b.velocity.z = Trig.sin(n * .013 + i * 2) * 4;
				if (b.grounded && (n + i) % 97 == 0)
					b.velocity.y = 6;
			}
			step();
			if (n % 60 == 59)
				for (b in bodies) {
					add(x(b));
					add(y(b));
					add(z(b));
					add(b.velocity.y);
					check(y(b) > -5, 'a body stays on the level: ${y(b)}');
				}
		}
		if (hash != RECORDED)
			trace('the mesh world\'s hash is $hash');
		check(hash == RECORDED, 'the mesh world\'s hash is $hash, not the one recorded');
	}

	// A crowd walking into each other over uneven ground after a wait, paused or before it is there: its places are the same to the bit
	// however long the wait was.
	static function repeats():Void {
		var wanted:Null<Array<Float>> = null;
		for (wait in 0...9) {
			start();
			var idle = scene.world.root.add(new Body3d(new SphereShape(.5)));
			idle.transform.position.set(0, 50, 0);
			step(wait);
			scene.world.root.add(new Collider3d(new MeshShape3d(meshOf(grid(12, 12, (x, z) -> .4 * Trig.sin(x * .9) * Trig.cos(z * .7))))));
			// With the floor and the idle body they are 40 colliders, a multiple of the turns, so each wait's have the same.
			var bodies = [];
			for (i in 0...38) {
				var body = scene.world.root.add(new Body3d(new CapsuleShape3d(.35, 1.8)));
				body.transform.position.set(-6 + i % 8 * 1.6, 1.6, -4 + (i >> 3) * 1.7);
				body.gravity = 20;
				body.stepHeight = .4;
				body.pushable = true;
				bodies.push(body);
			}
			for (_ in 0...wait)
				Colliders3d.step(scene, STEP, true);
			for (k in 0...150) {
				for (body in bodies) {
					var p = body.transform.position,
						far = Math.max(1e-6, Math.sqrt(p.x * p.x + p.z * p.z));
					body.velocity.x = -3 * p.x / far;
					body.velocity.z = -3 * p.z / far;
				}
				step();
			}
			var places = [];
			for (body in bodies) {
				var p = body.transform.position;
				places.push(p.x);
				places.push(p.y);
				places.push(p.z);
			}
			if (wanted == null)
				wanted = places;
			for (i in 0...places.length)
				check(places[i] == wanted[i], 'after a wait of $wait steps, body ${Std.int(i / 3)} is where it is without one');
		}
	}

	static function main():Void {
		standing();
		reused();
		resting();
		listed();
		walls();
		slopes();
		walking();
		steps();
		stairs();
		leaningWall();
		roundedSlope();
		speeds();
		moving();
		shared();
		queries();
		edited();
		later();
		modelColliders();
		world();
		repeats();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
