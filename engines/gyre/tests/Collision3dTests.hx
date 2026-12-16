import helix.geometry.Ray3d;
import helix.gyre.Body3d;
import helix.gyre.Collider3d;
import helix.gyre.ColliderHit3d;
import helix.gyre.ColliderShape3d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Node3d;
import helix.gyre.Scene;
import helix.gyre.collision.Colliders3d;
import helix.math.Quaternion;
import helix.gyre.SphereShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.BoxShape;
import helix.gyre.BodyShape3d;

/** Checks Gyre's 3D arcade collision (`Collider3d`, `Body3d`, `SceneLayer3d.findColliders` and `castRay`) over the renderer tests' fakes, for
	boxes, spheres and capsules: a body falling, resting, walking on flats and slopes turned about each axis, jumping and sliding; seams,
	corners and gaps; fast bodies; a body moved out of a solid; moving solids with bodies on them and in their way; one-way colliders;
	triggers, touches and the callbacks that change the tree; groups; turned, scaled, mirrored and tilted shapes; steps climbed; sliding
	around a capsule; the queries; the pause, the layers and the fixed steps' order; a crowd; and shapes without a size. The worlds at
	random are `CollisionWorlds3dTests`. */
@:access(helix.gyre)
@:access(helix.gyre.collision)
@:access(SceneLayer2dTests)
@:access(RendererTests)
class Collision3dTests {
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

	// A scene entered, empty.
	static function start():Void {
		for (collider in Colliders3d.live.copy())
			if (!collider.disposed)
				collider.dispose();
		scene = new Scene3d();
		SceneLayer2dTests.start(scene, {
			title: "collision",
			designWidth: 100,
			designHeight: 75,
			fixedStep: STEP
		});
	}

	static function step(count = 1):Void
		for (_ in 0...count)
			Colliders3d.step(scene, STEP, false);

	// A turn about an axis.
	static function turned(node:Node3d, axisX:Float, axisY:Float, axisZ:Float, radians:Float):Void
		Quaternion.fromAxisAngle(axisX, axisY, axisZ, radians, node.transform.rotation);

	static function solid(shape:ColliderShape3d, x:Float, y:Float, z:Float):Collider3d {
		var collider = scene.world.root.add(new Collider3d(shape));
		collider.transform.position.set(x, y, z);
		return collider;
	}

	static function trigger(shape:ColliderShape3d, x:Float, y:Float, z:Float):Collider3d {
		var collider = solid(shape, x, y, z);
		collider.isTrigger = true;
		return collider;
	}

	static function body(shape:BodyShape3d, x:Float, y:Float, z:Float, gravity = 0.):Body3d {
		var body = scene.world.root.add(new Body3d(shape));
		body.transform.position.set(x, y, z);
		body.gravity = gravity;
		return body;
	}

	// A floor whose top is at y 0.
	static function floor(size = 40.):Collider3d
		return solid(new BoxShape(size, 1, size), 0, -.5, 0);

	static function x(node:Node3d):Float
		return node.transform.position.x;

	static function y(node:Node3d):Float
		return node.transform.position.y;

	static function z(node:Node3d):Float
		return node.transform.position.z;

	// The three shapes a body is tested as, and how far each reaches below its middle.
	static final SHAPES:Array<BodyShape3d> = [new BoxShape(1, 1, 1), new SphereShape(.5), new CapsuleShape3d(.5, 2)];

	static function below(shape:BodyShape3d):Float
		return Std.isOfType(shape,
			BoxShape) ? (cast shape : BoxShape).height / 2 : Std.isOfType(shape,
			SphereShape) ? (cast shape : SphereShape).radius : (cast shape : CapsuleShape3d).height / 2;

	// A body that falls rests exactly on the floor, grounded each step, and jumps.
	static function falling():Void {
		for (shape in SHAPES) {
			start();
			var ground = floor();
			var b = body(shape, 0, 5, 0, 20);
			var rest = below(shape);
			check(b.airTime == Math.POSITIVE_INFINITY, "a body that wasn't grounded has been in the air for ever");
			step();
			checkNear(b.velocity.y, -20 / 60, "gravity grows the velocity downward");
			checkNear(y(b), 5 - 20 / 3600, "the velocity moves the body in the same step");
			check(!b.grounded && b.blockedY == 0, "a falling body isn't grounded");
			step(80);
			check(b.grounded && b.blockedY == -1 && b.blockedX == 0 && b.blockedZ == 0, '$shape: a body that fell is grounded');
			checkNear(y(b), rest, '$shape: a body rests exactly on the floor', .01);
			check(b.velocity.y == 0 && b.airTime == 0 && b.floor == ground, "a grounded body doesn't fall");
			var at = y(b);
			for (_ in 0...200) {
				step();
				check(b.grounded && y(b) == at && x(b) == 0 && z(b) == 0, '$shape: a body at rest stays exactly where it is, grounded');
			}
			b.velocity.y = 6;
			step();
			check(!b.grounded && y(b) > at + .05 && b.airTime == Math.POSITIVE_INFINITY, "a body jumps");
			step(80);
			check(b.grounded && near(y(b), at, .01), "and lands");
			// A jump into a ceiling ends there.
			solid(new BoxShape(4, 1, 4), 0, 3.5, 0);
			b.velocity.y = 200;
			step();
			check(b.blockedY == 1 && near(y(b), 3 - (Std.isOfType(shape, CapsuleShape3d) ? 1 : .5), .05) && b.velocity.y == 0,
				'$shape: a ceiling stops a jump: ${y(b)}');
			step(80);
			check(b.grounded, "and the body falls again");
			ground.enabled = false;
			b.maxFallSpeed = 5;
			step(100);
			check(b.velocity.y == -5 && !b.grounded && b.floor == null, "maxFallSpeed limits the fall");
			checkNear(b.airTime, 100 * STEP, "airTime counts the seconds since the ground");
		}
	}

	// A wall removes the velocity against it alone.
	static function walls():Void {
		for (shape in SHAPES) {
			start();
			solid(new BoxShape(1, 10, 10), 3, 0, 0);
			var b = body(shape, 0, 0, 0);
			b.velocity.set(31, 0, 6);
			step(4);
			checkNear(x(b), 2, '$shape: a wall stops a body exactly', .01);
			checkNear(z(b), .4, "which slides along it");
			check(b.velocity.x == 0 && b.velocity.z == 6 && b.velocity.y == 0 && b.blockedX == 1 && b.blockedZ == 0 && !b.grounded,
				'$shape: only the velocity against the wall is removed: ${b.velocity}, ${b.blockedX} ${b.blockedZ} ${b.grounded}');
			step();
			check(b.blockedX == 0, "a body that doesn't move into the wall isn't blocked by it");
			b.velocity.set(-30, 0, 0);
			step();
			checkNear(x(b), 1.5, "a body leaves a wall freely", .01);
			// A wall turned about y: along it, never faster.
			start();
			var wall = solid(new BoxShape(1, 10, 40), 3, 0, 0);
			turned(wall, 0, 1, 0, .4);
			b = body(shape, 0, 0, 0);
			b.velocity.set(10, 0, 0);
			var blocked = false;
			for (_ in 0...60) {
				step();
				if (b.blockedX != 0)
					blocked = b.blockedX == 1 && b.blockedZ == -1;
			}
			var speed = b.velocity.length;
			checkNear(speed, 10 * Math.sin(.4), '$shape: a turned wall leaves the velocity along it');
			check(b.velocity.z > 0 && blocked, 'and the body slides along it, blocked on both sides across as it met it: ${b.velocity}');
			// A corner stops a body, and it doesn't shake there.
			start();
			solid(new BoxShape(1, 20, 20), 4, 0, 0);
			solid(new BoxShape(20, 20, 1), 0, 0, 4);
			b = body(shape, 0, 0, 0);
			for (_ in 0...60) {
				b.velocity.set(30, 0, 45);
				step();
			}
			checkNear(x(b), 3, "a corner stops a body across x", .01);
			checkNear(z(b), 3, "and across z", .01);
			var restX = x(b), restZ = z(b);
			b.velocity.set(30, 0, 45);
			step();
			check(x(b) == restX && z(b) == restZ, "and it doesn't shake there");
			check(b.velocity.x == 0 && b.velocity.z == 0 && b.blockedX == 1 && b.blockedZ == 1, "both velocities removed");
			b.velocity.set(0, 0, -60);
			step();
			checkNear(z(b), restZ - 1, "a body leaves a corner freely");
			// Under a tilted roof, without gravity: along it.
			start();
			var roof = solid(new BoxShape(40, 1, 40), 0, 3, 0);
			turned(roof, 0, 0, 1, .4);
			b = body(shape, 0, 0, 0);
			b.velocity.set(0, 10, 0);
			var ceiling = false;
			for (_ in 0...60) {
				step();
				if (b.blockedY == 1)
					ceiling = true;
			}
			checkNear(b.velocity.length, 10 * Math.sin(.4), '$shape: a tilted roof leaves the velocity along it');
			check(b.velocity.x > 0 && b.velocity.y > 0 && ceiling, 'and the body slides up along it, a ceiling as it met it: ${b.velocity}');
		}
	}

	// A body stands still on a slope of up to 45 degrees, turned about any axis, and slides down a steeper one.
	static function slopes():Void {
		for (shape in SHAPES)
			for (axis in [[0., 0, 1], [1., 0, 0], [Math.sqrt(.5), 0, Math.sqrt(.5)]])
				for (turn in [-Math.PI / 4, -.5, -.1, .1, .5, Math.PI / 4, .9, -.9, 1.2]) {
					start();
					var ramp = solid(new BoxShape(60, 4, 60), 0, -10, 0);
					turned(ramp, axis[0], axis[1], axis[2], turn);
					var b = body(shape, 0, 0, 0, 20);
					b.velocity.y = -5;
					step(90);
					if (Math.abs(turn) < .8) {
						check(b.grounded, '$shape: a body stands on a slope of $turn about $axis');
						var restX = x(b), restY = y(b), restZ = z(b);
						check(restX == 0 && restZ == 0, '$shape: and landed straight down on it: $restX, $restZ');
						for (_ in 0...60) {
							step();
							check(b.grounded && b.airTime == 0 && x(b) == restX && y(b) == restY && z(b) == restZ && b.velocity.length == 0,
								'$shape: it stays there, $turn about $axis');
						}
						// Walking up and down it, it stays on it, along it at its speed across.
						for (way in [3., -3.])
							for (_ in 0...30) {
								var fromX = x(b), fromY = y(b), fromZ = z(b);
								b.velocity.set(way, 0, way / 2);
								step();
								var moved = Math.sqrt(Math.pow(x(b) - fromX, 2) + Math.pow(y(b) - fromY, 2) + Math.pow(z(b) - fromZ, 2));
								check(b.grounded, '$shape: walking on a slope of $turn about $axis, it stays on it');
								checkNear(moved, Math.sqrt(way * way * 1.25) / 60, '$shape: at its speed across, $turn about $axis', 1e-6);
							}
					} else {
						check(!b.grounded || b.wedged, '$shape: a slope of $turn about $axis is too steep to stand on');
						var fromY = y(b);
						step(10);
						check(y(b) < fromY - .01, '$shape: and the body slides down it');
					}
				}
	}

	// A body walks over a flat, up a slope, over its top and down the other side, grounded at each step.
	static function hill():Void {
		for (shape in SHAPES) {
			start();
			floor(100);
			// Two ramps of .4 radians, their tops meeting at x 12.
			var a = .4;
			var up = solid(new BoxShape(9 / Math.cos(a), 1, 6), 7.5 + .5 * Math.sin(a), 3.5 * Math.tan(a) - .5 * Math.cos(a), 0);
			turned(up, 0, 0, 1, a);
			var down = solid(new BoxShape(9 / Math.cos(a), 1, 6), 16.5 - .5 * Math.sin(a), 3.5 * Math.tan(a) - .5 * Math.cos(a), 0);
			turned(down, 0, 0, 1, -a);
			var b = body(shape, 0, below(shape), 0, 20);
			step(5);
			var top = 0.;
			for (k in 0...420) {
				b.velocity.x = 4;
				step();
				check(b.grounded && b.airTime == 0, '$shape: a body walking over a hill is grounded at step $k, at ${x(b)}, ${y(b)}');
				top = Math.max(top, y(b));
			}
			check(x(b) > 22 && top > 2 && near(y(b), below(shape), .01), '$shape: and passed it: ${x(b)}, ${y(b)}');
		}
	}

	// airTime: the seconds since a body walked off the ground, infinite from a jump until the body is grounded again.
	static function airTimes():Void {
		for (shape in SHAPES) {
			start();
			solid(new BoxShape(10, 1, 10), 0, -.5, 0);
			solid(new BoxShape(60, 1, 60), 0, -20.5, 0);
			var b = body(shape, 4, below(shape), 0, 20);
			step(3);
			check(b.airTime == 0, "a grounded body's airTime is 0");
			b.velocity.x = 6;
			var off = -1;
			for (k in 0...30) {
				b.velocity.x = 6;
				step();
				if (!b.grounded && off < 0)
					off = k;
			}
			check(off > 0
				&& near(b.airTime, (30 - off) * STEP, 1e-9), '$shape: airTime counts from the step that walked off: ${b.airTime}');
			b.velocity.set(0, 5, 0);
			check(b.airTime == Math.POSITIVE_INFINITY, "a jump in the air ends it at once");
			step(20);
			check(b.airTime == Math.POSITIVE_INFINITY, "past the top of the jump too");
			step(300);
			check(b.grounded && b.airTime == 0, "until the body is grounded again");
		}
	}

	// maxSlope: the steepest ground a body walks on.
	static function maxSlopes():Void {
		for (shape in SHAPES)
			for (limit in [0., .3, Math.PI / 4, 1.2]) {
				start();
				var ramp = solid(new BoxShape(60, 4, 60), 0, -10, 0);
				turned(ramp, 0, 0, 1, .5);
				var b = body(shape, 0, 0, 0, 20);
				b.maxSlope = limit;
				step(90);
				check(b.grounded == (limit >= .5), '$shape: a body of maxSlope $limit on a slope of .5 stands: ${b.grounded}');
			}
		start();
		var b = body(new SphereShape(.5), 0, 0, 0);
		b.maxSlope = Math.NaN;
		check(b.maxSlope == 0, "a maxSlope that isn't a number is 0");
		b.maxSlope = 9;
		check(b.maxSlope == Math.PI / 2, "and one past a wall is π/2");
		b.stepHeight = -1;
		check(b.stepHeight == 0, "a stepHeight below 0 is 0");
		b.stepHeight = Math.NaN;
		check(b.stepHeight == 0, "and one that isn't a number");
	}

	// Between two steep slopes facing each other, a body rests on both.
	static function wedges():Void {
		for (shape in SHAPES)
			for (axis in [[0., 0, 1], [1., 0, 0]]) {
				start();
				var left = solid(new BoxShape(10, 1, 10), -2 * axis[2], 0, -2 * axis[0]);
				turned(left, axis[0], axis[1], axis[2], -1.1 * (axis[2] > 0 ? 1 : -1));
				var right = solid(new BoxShape(10, 1, 10), 2 * axis[2], 0, 2 * axis[0]);
				turned(right, axis[0], axis[1], axis[2], 1.1 * (axis[2] > 0 ? 1 : -1));
				var b = body(shape, 0, 6, 0, 20);
				step(120);
				var restY = y(b);
				step(30);
				check(b.grounded && b.wedged && y(b) == restY && b.airTime == 0, '$shape: a body rests between two steep slopes about $axis: ${y(b)}');
			}
	}

	// Floors of many pieces, at every speed, never catch a body.
	static function seams():Void {
		for (shape in SHAPES)
			for (speed in [1., 5, 30, 300])
				for (way in [[1., 0], [0., 1], [Math.sqrt(.5), Math.sqrt(.5)]]) {
					start();
					for (i in -20...21)
						for (j in -20...21)
							solid(new BoxShape(1, 1, 1), i, -.5, j);
					var b = body(shape, -15, below(shape), -15, 20);
					step(3);
					var restY = y(b);
					for (k in 0...(speed > 30 ? 5 : 40)) {
						b.velocity.set(speed * way[0], 0, speed * way[1]);
						step();
						check(b.grounded && y(b) == restY && b.blockedX == 0 && b.blockedZ == 0,
							'$shape: a body crossing a floor of pieces at $speed along $way doesn\'t catch: step $k at ${x(b)}, ${y(b)}, ${z(b)}');
						checkNear(b.velocity.x, speed * way[0], "and retains its speed");
					}
					// Without gravity, along the floor pressed into it.
					start();
					for (i in -20...21)
						for (j in -20...21)
							solid(new BoxShape(1, 1, 1), i, -.5, j);
					b = body(shape, -15, below(shape), -15);
					for (k in 0...(speed > 30 ? 5 : 40)) {
						b.velocity.set(speed * way[0], -1, speed * way[1]);
						step();
						check(near(y(b), below(shape), .01) && b.blockedX == 0 && b.blockedZ == 0,
							'$shape: a body pressed along a floor of pieces at $speed doesn\'t catch: step $k');
					}
				}
	}

	// A body exactly as large as a gap passes through, and one larger doesn't.
	static function gaps():Void {
		for (size in [[1., 1], [1.2, 0], [.99, 1]]) {
			start();
			solid(new BoxShape(1, 4, 2), -1, 0, 5);
			solid(new BoxShape(1, 4, 2), 1, 0, 5);
			var b = body(new BoxShape(size[0], 1, 1), 0, 0, 0);
			b.velocity.z = 3;
			step(240);
			check((z(b) > 8) == (size[1] == 1), 'a box of ${size[0]} in a gap of 1 passes: ${z(b)}');
		}
		for (radius in [.5, .6]) {
			start();
			solid(new BoxShape(1, 4, 2), -1, 0, 5);
			solid(new BoxShape(1, 4, 2), 1, 0, 5);
			var b = body(new SphereShape(radius), 0, 0, 0);
			b.velocity.z = 3;
			step(240);
			check((z(b) > 8) == (radius == .5), 'a sphere of $radius in a gap of 1 passes: ${z(b)}');
		}
	}

	// A body doesn't pass through a thin wall at any speed.
	static function speeds():Void {
		for (shape in SHAPES.concat([new BoxShape(.01, .01, .01)]))
			for (turn in [0., .5])
				for (speed in [10., 1e2, 1e3, 1e4, 1e6, 1e8, 1e12]) {
					start();
					var wall = solid(new BoxShape(.05, 40, 40), 10, 0, 0);
					turned(wall, 0, 1, 0, turn);
					var b = body(shape, 0, 0, 0);
					b.velocity.x = speed;
					step(speed < 1e2 ? 120 : 12);
					check((x(b) - 10) * Math.cos(turn) - z(b) * Math.sin(turn) < 0,
						'$shape: a body at $speed is stopped by a thin wall, turned $turn: ${x(b)}');
				}
	}

	// A body placed inside a solid is moved out the shortest way.
	static function inside():Void {
		for (place in [
			[0., 1.8, 0., 0., 2.5, 0.],
			[3.6, .2, 0., 4.5, .2, 0.],
			[0., 0., -3.7, 0., 0., -4.5],
			[0., -1.7, .5, 0., -2.5, .5]
		]) {
			start();
			solid(new BoxShape(8, 4, 8), 0, 0, 0);
			var b = body(new BoxShape(1, 1, 1), place[0], place[1], place[2]);
			step();
			checkNear(x(b), place[3], 'a body at $place is moved out across x', .01);
			checkNear(y(b), place[4], 'along y', .01);
			checkNear(z(b), place[5], 'and across z', .01);
		}
		start();
		solid(new SphereShape(2), 0, 0, 0);
		var b = body(new SphereShape(.5), .3, .4, 0);
		step();
		checkNear(x(b), 1.5, "a sphere out of a sphere", .01);
		checkNear(y(b), 2, "along the line of their middles", .01);
		start();
		solid(new CapsuleShape3d(1, 6), 0, 0, 0);
		b = body(new SphereShape(.5), .3, 1, .4);
		step();
		checkNear(x(b), .9, "a sphere out of a capsule", .01);
		checkNear(y(b), 1, "across its segment", .01);
		checkNear(z(b), 1.2, "the shortest way", .01);
		// Out of a turned box along its normals, whichever side is nearest.
		for (turn in [.5, -1.2, 2.5])
			for (side in 0...6) {
				start();
				var box = solid(new BoxShape(8, 4, 6), 0, 0, 0);
				turned(box, 1, 1, 0, turn);
				var world = box.computeWorld();
				var axis = side % 3, sign = side < 3 ? 1 : -1;
				var half = [4., 2, 3][axis];
				var n = world.transformDirection(axis == 0 ? sign : 0, axis == 1 ? sign : 0, axis == 2 ? sign : 0).normalize();
				b = body(new SphereShape(.5), n.x * (half + .2), n.y * (half + .2), n.z * (half + .2));
				step();
				checkNear(x(b), n.x * (half + .5), 'out of a turned box across x, $turn, $side', .01);
				checkNear(y(b), n.y * (half + .5), 'along y, $turn, $side', .01);
				checkNear(z(b), n.z * (half + .5), 'and across z, $turn, $side', .01);
			}
		// Out of a floor of pieces, up, though the nearest side is another piece's.
		start();
		for (i in -3...4)
			for (j in -3...4)
				solid(new BoxShape(1.6, 1.6, 1.6), i * 1.6, 6, j * 1.6);
		b = body(new BoxShape(1, 1, 1), .5, 6.5, .3, 20);
		step(2);
		check(b.grounded && near(y(b), 7.3, .05), 'a body is moved out of a floor of pieces: ${x(b)}, ${y(b)}, ${z(b)}');
		// Between a solid and a wall, it isn't moved out through the wall.
		start();
		solid(new BoxShape(4, 4, 4), 0, 0, 0);
		solid(new BoxShape(.1, 10, 10), 2.15, 0, 0);
		b = body(new BoxShape(1, 1, 1), 1.52, 0, 0);
		step(5);
		check(x(b) < 2.1, 'a body isn\'t moved out through another wall: ${x(b)}');
		// A one-way solid doesn't move it out.
		start();
		solid(new BoxShape(8, 4, 8), 0, 0, 0).oneWay = true;
		b = body(new BoxShape(1, 1, 1), 0, 0, 0);
		step(3);
		check(x(b) == 0 && y(b) == 0 && z(b) == 0, "a body inside a one-way collider stays");
	}

	// Solids that the application moves move the bodies on them and push those in their way.
	static function moving():Void {
		for (shape in SHAPES) {
			start();
			var platform = solid(new BoxShape(10, 1, 10), 0, -.5, 0);
			var b = body(shape, 1, 3, .5, 20);
			step(60);
			check(b.grounded && b.floor == platform, "it landed on the platform");
			// Across, up, down, fast.
			for (by in [
				[.2, 0., 0.],
				[0., 0., -.3],
				[0., .4, 0.],
				[0., -.4, 0.],
				[.5, -.7, .3],
				[-3., 2., 1.],
				[0., 2.5, 0.],
				[0., -2.5, 0.]
			])
				for (_ in 0...10) {
					var position = platform.transform.position;
					position.set(position.x + by[0], position.y + by[1], position.z + by[2]);
					step();
					check(b.grounded && b.floor == platform, '$shape: a platform moves a body on it by $by');
					checkNear(x(b), x(platform) + 1, 'across x with it, by $by', .01);
					checkNear(z(b), z(platform) + .5, 'across z with it, by $by', .01);
					checkNear(y(b), y(platform) + .5 + below(shape), 'on it, by $by', .02);
				}
			// Turning about y, the body stays on it and turns around its middle.
			var distance = Math.sqrt(Math.pow(x(b) - x(platform), 2) + Math.pow(z(b) - z(platform), 2));
			for (k in 0...30) {
				turned(platform, 0, 1, 0, (k + 1) * .02);
				step();
				check(b.grounded, "a turning platform has a body stay on it");
			}
			checkNear(Math.sqrt(Math.pow(x(b) - x(platform), 2) + Math.pow(z(b) - z(platform), 2)), distance, "and turns it around its middle", .01);
			// Stopped, it doesn't move the body.
			var restX = x(b), restY = y(b), restZ = z(b);
			step(5);
			check(x(b) == restX && y(b) == restY && z(b) == restZ && b.grounded, 'a platform that stopped doesn\'t move a body on it');
			// Under a node that moves.
			start();
			var mover = scene.world.root.add(new Node3d());
			var lift = mover.add(new Collider3d(new BoxShape(10, 1, 10)));
			lift.transform.position.y = -.5;
			b = body(shape, 0, 2, 0, 20);
			step(60);
			mover.transform.position.x += .3;
			step();
			checkNear(x(b), .3, "a platform under a moved node moves a body on it", .01);
			// At most to a wall.
			solid(new BoxShape(1, 20, 20), 4, 0, 0);
			for (_ in 0...30) {
				mover.transform.position.x += .3;
				step();
			}
			checkNear(x(b), 3.5 - (Std.isOfType(shape, BoxShape) ? .5 : .5), "a body on a platform is stopped by a wall", .01);
		}
		// Pushed across by a wall, at any speed.
		for (speed in [.1, .5, 3, 30]) {
			start();
			var wall = solid(new BoxShape(1, 10, 10), 0, 0, 0);
			var b = body(new BoxShape(1, 1, 1), 1, 2, 0);
			step();
			for (k in 1...5) {
				wall.transform.position.x += speed;
				step();
				checkNear(x(b), 1 + speed * k, 'a wall pushes a body by $speed', .02);
				checkNear(y(b), 2, "straight");
			}
			wall.transform.position.x -= speed;
			step();
			checkNear(x(b), 1 + speed * 4, "and doesn't pull it", .02);
		}
		// Each way.
		for (way in [[-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1]]) {
			start();
			var wall = solid(new BoxShape(6, 6, 6), 0, 0, 0);
			var b = body(new BoxShape(1, 1, 1), way[0] * 3.5, way[1] * 3.5, way[2] * 3.5);
			step();
			wall.transform.position.set(way[0] * 20, way[1] * 20, way[2] * 20);
			step();
			checkNear(x(b), way[0] * 23.5, 'a wall pushes a body by $way across x', .02);
			checkNear(y(b), way[1] * 23.5, 'along y', .02);
			checkNear(z(b), way[2] * 23.5, 'across z', .02);
		}
		// Pushed against a wall, it isn't pushed through.
		start();
		var wall = solid(new BoxShape(1, 10, 10), 0, 0, 0);
		solid(new BoxShape(.1, 40, 40), 5, 0, 0);
		var b = body(new BoxShape(1, 1, 1), 1.5, 0, 0);
		for (_ in 0...60) {
			wall.transform.position.x += .2;
			step();
			check(x(b) < 5 || x(wall) > 6, 'a pushed body isn\'t pushed through a wall: ${x(b)}');
			if (x(wall) > 6)
				break;
		}
		check(x(b) < 5, "or moved out through it");
		// A platform rising from below lifts a body that wasn't on it.
		start();
		var platform = solid(new BoxShape(10, 1, 10), 0, -10, 0);
		b = body(new BoxShape(1, 1, 1), 0, 0, 0);
		for (_ in 0...10) {
			platform.transform.position.y += 2;
			step();
		}
		checkNear(y(b), y(platform) + 1, "a rising platform lifts a body", .02);
		// A platform that begins to be tested elsewhere doesn't sweep the bodies between.
		start();
		wall = solid(new BoxShape(1, 10, 10), 0, 0, 0);
		b = body(new BoxShape(1, 1, 1), 5, 0, 0);
		step();
		wall.enabled = false;
		step();
		wall.transform.position.x = 10;
		wall.enabled = true;
		step();
		check(x(b) == 5, "a solid placed elsewhere while disabled doesn't push");
		// A platform tilting about z and about x moves a body standing on it with it, at its place on the platform.
		for (axis in [[0., 0, 1], [1., 0, 0]])
			for (shape in SHAPES) {
				start();
				var tilting = solid(new BoxShape(10, 1, 10), 0, -.5, 0);
				var b = body(shape, 1.5, 3, 1, 20);
				step(60);
				var local = tilting.computeWorld().invert().transformPoint(x(b), y(b), z(b));
				for (k in 0...20) {
					turned(tilting, axis[0], axis[1], axis[2], (k + 1) * .01);
					step();
				}
				var now = tilting.computeWorld().invert().transformPoint(x(b), y(b), z(b));
				// An upright body rests on its lowest edge or its round bottom's lowest place, so its middle moves on the platform a little as it tilts.
				check(b.grounded && now.distance(local) < .25,
					'$shape: a platform tilting about $axis moves a body with it, at its place on it: ${local.x}, ${local.y}, ${local.z} now ${now.x}, ${now.y}, ${now.z}');
			}
		// A turning paddle pushes a body around it.
		start();
		var paddle = solid(new BoxShape(6, 1, .4), 3, 0, 0);
		var hub = scene.world.root.add(new Node3d());
		hub.add(paddle);
		b = body(new SphereShape(.5), 4, 0, 1);
		step();
		for (k in 0...40) {
			turned(hub, 0, 1, 0, -(k + 1) * .05);
			step();
		}
		var angle = Math.atan2(z(b), x(b));
		check(angle > 1.5, 'a turning paddle sweeps a body around: $angle');
	}

	// One-way colliders stop a body that lands on them from above.
	static function oneWays():Void {
		for (shape in SHAPES) {
			start();
			floor();
			var ledge = solid(new BoxShape(10, .8, 10), 0, 3, 0);
			ledge.oneWay = true;
			var b = body(shape, 0, 8, 0, 20);
			step(120);
			check(b.grounded && b.floor == ledge && near(y(b), 3.4 + below(shape), .01), '$shape: a body lands on a one-way collider');
			// From below it jumps through.
			ledge.transform.position.y = 2.6 + below(shape) * 2;
			b.transform.position.set(0, below(shape), 0);
			step(3);
			b.velocity.y = 12;
			var landed = false;
			for (_ in 0...200) {
				step();
				if (b.grounded && b.floor == ledge)
					landed = true;
			}
			check(landed, '$shape: a body jumps through a one-way collider and lands on it');
			// From the side it walks through.
			b.transform.position.set(-8, y(ledge), 0);
			b.gravity = 0;
			b.velocity.set(6, 0, 0);
			step(120);
			check(x(b) > 3, '$shape: a body passes through a one-way collider from the side: ${x(b)}');
			// Tilted past 45 degrees, it doesn't stop anything.
			start();
			var steep = solid(new BoxShape(10, .8, 10), 0, 3, 0);
			steep.oneWay = true;
			turned(steep, 0, 0, 1, .9);
			b = body(shape, 0, 8, 0, 20);
			step(120);
			check(b.floor != steep && y(b) < 1.2, '$shape: a steep one-way collider doesn\'t stop a body: ${y(b)}');
		}
	}

	// A log of the callbacks.
	static var log:Array<String> = [];

	static function logged():String {
		var text = log.join(" ");
		log = [];
		return text;
	}

	static function listen(collider:Collider3d, name:String):Void {
		collider.name = name;
		collider.onEnter = other -> log.push('$name+${other.name}');
		collider.onExit = other -> log.push('$name-${other.name}');
	}

	static function touches():Void {
		log = [];
		start();
		var coin = trigger(new SphereShape(.5), 5, 0, 0);
		var b = body(new BoxShape(1, 1, 1), 0, 0, 0);
		listen(coin, "coin");
		listen(b, "body");
		step();
		check(logged() == "", "a touch hasn't begun");
		b.transform.position.x = 4.2;
		step();
		check(logged() == "body+coin coin+body", "a body in a trigger has touched it, both called");
		step(3);
		check(logged() == "", "once");
		b.transform.position.x = 0;
		step();
		check(logged() == "body-coin coin-body", "and ended as it leaves");
		// Through it in one step.
		b.velocity.x = 600;
		step();
		check(x(b) == 10 && logged() == "body+coin coin+body", "a body that passes through a trigger in one step has touched it");
		b.velocity.x = 0;
		step();
		check(logged() == "body-coin coin-body", "and left it the step after");
		// Through one along z.
		var gate = trigger(new BoxShape(1, 1, .2), 10, 0, 5);
		listen(gate, "gate");
		b.transform.position.set(10, 0, 0);
		step();
		logged();
		b.velocity.z = 600;
		step();
		check(logged() == "body+gate gate+body", "a body that passes through a trigger along z in one step has touched it");
		b.velocity.z = 0;
		gate.dispose();
		b.transform.position.set(10, 0, 0);
		step();
		logged();
		// Beside it isn't touching.
		b.transform.position.x = 4;
		step();
		check(logged() == "", "a body flush with a trigger doesn't touch it");
		// Disabled, removed, disposed.
		b.transform.position.x = 5;
		step();
		logged();
		coin.enabled = false;
		step();
		check(logged() == "body-coin coin-body", "a collider disabled stops its touches");
		coin.enabled = true;
		step();
		check(logged() == "body+coin coin+body", "and enabled begins them");
		scene.world.root.remove(coin);
		step();
		check(logged() == "body-coin coin-body", "one removed stops them");
		scene.world.root.add(coin);
		step();
		logged();
		coin.dispose();
		step();
		check(logged() == "body-coin", "of one disposed, the other is called");
		var pad = trigger(new BoxShape(5, 5, 5), 5, 0, 0);
		listen(pad, "pad");
		step();
		logged();
		b.dispose();
		step();
		check(logged() == "pad-body", "of a body disposed, the trigger is called");
		step(2);
		check(logged() == "" && Colliders3d.live.indexOf(b) < 0, "once");

		// A solid touches a body that rests against it.
		start();
		var ground = floor();
		b = body(new CapsuleShape3d(.5, 2), 0, 3, 0, 20);
		listen(ground, "floor");
		listen(b, "body");
		step(80);
		check(logged() == "body+floor floor+body", "a solid landed on is touched");
		step(60);
		check(logged() == "", "and stays so");
		b.velocity.y = 5;
		step(5);
		check(logged() == "body-floor floor-body", "until the body jumps");
		step(80);
		logged();
		// A bullet that meets a wall and is disposed in the same step.
		start();
		var wall = solid(new BoxShape(1, 10, 10), 5, 0, 0);
		var bullet = body(new SphereShape(.1), 0, 0, 0);
		bullet.velocity.x = 600;
		listen(wall, "wall");
		listen(bullet, "bullet");
		bullet.onEnter = other -> {
			log.push("hit " + other.name);
			bullet.dispose();
		};
		step();
		check(logged() == "hit wall wall+bullet", "a callback may dispose its own body, and the wall's is called");
		step(2);
		check(logged() == "wall-bullet" && Colliders3d.live.indexOf(bullet) < 0, "and of its end");
		// A solid met on the way and left in the same step is touched too.
		start();
		wall = solid(new BoxShape(2, .4, 4), 5, 0, 0);
		turned(wall, 0, 0, 1, .5);
		b = body(new SphereShape(.1), 0, 0, 0);
		listen(b, "body");
		wall.name = "wall";
		b.velocity.x = 1200;
		step();
		check(logged() == "body+wall" && x(b) > 10, 'a wall met on the way is touched: ${x(b)}');
		// Two bodies touch once, the earlier's.
		start();
		var first = body(new SphereShape(.5), 0, 0, 0),
			second = body(new SphereShape(.5), .5, 0, 0);
		listen(first, "first");
		listen(second, "second");
		step();
		check(logged() == "first+second second+first", "two bodies that overlap touch once");
		second.transform.position.x = 3;
		step();
		check(logged() == "first-second second-first", "and stop");
		// A callback that removes the other before its own touch is reported.
		start();
		var a = trigger(new SphereShape(1), 0, 0, 0),
			c = trigger(new SphereShape(1), 0, 0, 0);
		b = body(new SphereShape(.5), 0, 0, 0);
		listen(a, "a");
		listen(c, "c");
		listen(b, "body");
		b.onEnter = other -> {
			log.push('body+${other.name}');
			(other == a ? c : a).dispose();
		};
		step();
		var told = logged();
		check(told == "body+a a+body" || told == "body+c c+body", 'a callback disposing of another collider: its touch doesn\'t begin: $told');
		step();
		check(logged() == "", "or end");
		// A callback that changes the scene's tree.
		start();
		var gate = trigger(new BoxShape(2, 2, 2), 0, 0, 0);
		b = body(new SphereShape(.5), 0, 0, 0);
		gate.onEnter = _ -> {
			gate.dispose();
			for (i in 0...5)
				trigger(new SphereShape(.5), i, 0, 0);
			b.transform.position.x = 20;
		};
		step(3);
		check(gate.disposed && x(b) == 20, "a callback may dispose of, add and move colliders");
	}

	// Groups and masks.
	static function groups():Void {
		start();
		var wall = solid(new BoxShape(1, 10, 10), 3, 0, 0);
		wall.group = 2;
		var b = body(new SphereShape(.5), 0, 0, 0);
		b.velocity.x = 6;
		b.mask = ~2;
		step(60);
		check(x(b) > 5, "a body that doesn't meet a group passes through it");
		start();
		wall = solid(new BoxShape(1, 10, 10), 3, 0, 0);
		wall.mask = 4;
		b = body(new SphereShape(.5), 0, 0, 0);
		b.velocity.x = 6;
		step(60);
		check(x(b) > 5, "or one whose mask doesn't include the body's group");
		start();
		wall = solid(new BoxShape(1, 10, 10), 3, 0, 0);
		wall.group = 3;
		b = body(new SphereShape(.5), 0, 0, 0);
		b.velocity.x = 6;
		b.mask = 2;
		step(60);
		checkNear(x(b), 2, "one of several groups is met by either", .01);
		// A body under a collider doesn't meet it, or one above.
		start();
		var carrier = solid(new BoxShape(4, 4, 4), 0, 0, 0);
		var rider = carrier.add(new Body3d(new SphereShape(.5)));
		rider.velocity.x = 3;
		step(10);
		check(x(rider) > .4, "a body doesn't meet the collider it is under");
	}

	// Shapes follow their nodes.
	static function shapes():Void {
		// A box under a scaled node, a mirrored one, and turned.
		for (scale in [[2., 1, 3], [-2., 1, 3], [2., -1, -3]]) {
			start();
			var node = scene.world.root.add(new Node3d());
			node.transform.scale.set(scale[0], scale[1], scale[2]);
			node.add(new Collider3d(new BoxShape(2, 2, 2)));
			var b = body(new SphereShape(.5), 1.9, 5, 2.9, 20);
			step(120);
			check(b.grounded && near(y(b), 1.5, .01), 'a box under a scale of $scale is scaled: ${y(b)}');
			b.transform.position.set(2.6, 5, 0);
			step(120);
			check(!b.grounded || y(b) < 1, 'and not past it: ${y(b)}');
		}
		// A sphere under a scale is a sphere of the largest.
		start();
		var ball = solid(new SphereShape(1), 0, 0, 0);
		ball.transform.scale.set(1, 3, -2);
		var b = body(new SphereShape(.5), 0, 10, 0, 20);
		b.velocity.y = -1;
		step(1);
		var hit = scene.world.castRay(new Ray3d().set(10, 0, 0, -1, 0, 0), 100);
		checkNear(hit.point.x, 3, "a sphere under an uneven scale is scaled by the largest");
		// A capsule under an uneven scale: its radius by the larger across, its height along it.
		start();
		var pole = solid(new CapsuleShape3d(.5, 4), 0, 0, 0);
		pole.transform.scale.set(2, 1.5, 1);
		hit = scene.world.castRay(new Ray3d().set(0, 0, 10, 0, 0, -1), 100);
		checkNear(hit.point.z, 1, "a capsule's radius is scaled by the larger of x and z");
		hit = scene.world.castRay(new Ray3d().set(0, 10, 0, 0, -1, 0), 100);
		checkNear(hit.point.y, 3, "and its height by y, end to end");
		pole.transform.scale.set(1, .2, 1);
		step();
		hit = scene.world.castRay(new Ray3d().set(0, 10, 0, 0, -1, 0), 100);
		checkNear(hit.point.y, .5, "one shorter than its width is a sphere");
		// A capsule tilted lies along its node's y.
		start();
		var log = solid(new CapsuleShape3d(.5, 6), 0, 0, 0);
		turned(log, 0, 0, 1, Math.PI / 2);
		b = body(new BoxShape(1, 1, 1), 1.5, 5, 0, 20);
		step(120);
		check(b.grounded && near(y(b), 1, .01), 'a body lands on a capsule lying down: ${y(b)}');
		b.transform.position.set(3.2, 5, 0);
		b.velocity.set(0, 0, 0);
		step(1);
		hit = scene.world.castRay(new Ray3d().set(-10, 0, 0, 1, 0, 0), 100);
		checkNear(hit.point.x, -3, "its length along its node's y");
		// A body under a turned and scaled parent stays upright, scaled.
		start();
		floor();
		var parent = scene.world.root.add(new Node3d());
		turned(parent, 1, 1, 0, .7);
		parent.transform.scale.set(2, 2, 2);
		var child = parent.add(new Body3d(new BoxShape(1, 1, 1)));
		child.gravity = 20;
		child.transform.position.set(0, 2, 0);
		step(120);
		var world = child.computeWorldPosition();
		check(child.grounded && near(world.y, 1, .01), 'a body under a turned parent stays upright, scaled: ${world.y}');
		// A turned box's top is ground, and a tilted one's slope.
		for (shape in SHAPES) {
			start();
			var plate = solid(new BoxShape(6, 1, 6), 0, -.5, 0);
			turned(plate, 0, 1, 0, .7);
			b = body(shape, .3, 3, .2, 20);
			step(120);
			check(b.grounded && near(y(b), below(shape), .01), '$shape: a box turned about y is ground: ${y(b)}');
			var tilt = new Quaternion();
			Quaternion.compose(Quaternion.fromAxisAngle(1, 0, 0, .3), plate.transform.rotation, tilt);
			plate.transform.rotation.copyFrom(tilt);
			step(60);
			var restX = x(b), restZ = z(b);
			step(30);
			check(b.grounded && x(b) == restX && z(b) == restZ, '$shape: and tilted, a slope it stands on');
		}
		// Shapes without a size aren't tested, and a body of one moves freely.
		for (shape in [
			new BoxShape(0, 1, 1),
			new SphereShape(0),
			new CapsuleShape3d(0, 2),
			new CapsuleShape3d(.5, 0),
			new SphereShape(Math.NaN),
			new BoxShape(1, Math.POSITIVE_INFINITY, 1)
		]) {
			start();
			solid(shape, 2, 0, 0);
			b = body(new SphereShape(.5), 0, 0, 0);
			b.velocity.x = 6;
			step(60);
			checkNear(x(b), 6, '$shape isn\'t tested', 1e-9);
			start();
			solid(new BoxShape(1, 10, 10), 3, 0, 0);
			b = body(shape, 0, 0, 0);
			b.velocity.set(6, 2, -3);
			step(60);
			checkNear(x(b), 6, 'a body of $shape moves freely', 1e-9);
			checkNear(y(b), 2, 'up', 1e-9);
			checkNear(z(b), -3, 'and across z', 1e-9);
		}
		start();
		var lost = solid(new BoxShape(1, 1, 1), Math.NaN, 0, 0);
		b = body(new SphereShape(.5), 0, 0, 0);
		b.velocity.x = 6;
		step(10);
		check(near(x(b), 1, 1e-9)
			&& scene.world.findColliders(0, 0, 0, 1e9).length == 1, "a collider whose place isn't a number isn't tested");
		lost.dispose();
	}

	// Steps up to stepHeight are climbed as a body walks; higher ones, and steep slopes, aren't.
	static function stairs():Void {
		for (shape in [new BoxShape(.8, 1.8, .8), new SphereShape(.4), new CapsuleShape3d(.4, 1.8)])
			for (height in [0., .1, .3]) {
				start();
				floor();
				for (i in 0...5)
					solid(new BoxShape(1, .25 * (i + 1), 4), 1.5 + i, .125 * (i + 1), 0);
				var b = body(shape, 0, below(shape), 0, 20);
				b.stepHeight = height;
				step(3);
				var always = true;
				for (_ in 0...240) {
					b.velocity.x = x(b) < 5.8 ? 3 : 0;
					step();
					if (!b.grounded || b.airTime != 0)
						always = false;
				}
				if (height >= .25) {
					check(x(b) > 5.5 && near(y(b), 1.25 + below(shape), .01), '$shape: a body of stepHeight $height climbs steps of .25: ${x(b)}, ${y(b)}');
					check(always, "grounded at each step");
				} else {
					// A round bottom meets the step's edge below its middle.
					var reach = Std.isOfType(shape, BoxShape) ? .4 : Math.sqrt(.4 * .4 - .15 * .15);
					check(near(x(b), 1 - reach, .01) && b.blockedX == 1, '$shape: one of stepHeight $height is stopped by them: ${x(b)}');
				}
			}
		// A slope steeper than maxSlope isn't climbed by steps.
		start();
		floor();
		var ramp = solid(new BoxShape(10, 1, 4), 5, 0, 0);
		turned(ramp, 0, 0, 1, 1);
		var b = body(new CapsuleShape3d(.4, 1.8), 0, .9, 0, 20);
		b.stepHeight = .3;
		for (_ in 0...240) {
			b.velocity.x = 3;
			step();
		}
		check(y(b) < 1.5, 'a steep slope isn\'t climbed by steps: ${y(b)}');
		// A wall higher than the step, then a low step beside a gap: not climbed.
		start();
		floor();
		solid(new BoxShape(1, .5, 4), 2, .25, 0);
		b = body(new BoxShape(.8, 1.8, .8), 0, .9, 0, 20);
		b.stepHeight = .3;
		for (_ in 0...120) {
			b.velocity.x = 3;
			step();
		}
		checkNear(x(b), 1.1, "a step higher than stepHeight stops the body", .01);
		// Down steps, a box follows them, grounded; a round bottom rolls off each edge.
		for (shape in [new BoxShape(.8, 1.8, .8), new CapsuleShape3d(.4, 1.8)]) {
			start();
			for (i in 0...5)
				solid(new BoxShape(1, 2 - .25 * i, 4), .5 + i, 1 - .125 * i, 0);
			// The ground past them a step below the last.
			solid(new BoxShape(40, 1, 40), 0, .25, 0);
			b = body(shape, .5, 2.9, 0, 20);
			b.stepHeight = .3;
			step(5);
			var grounded = 0;
			for (_ in 0...180) {
				b.velocity.x = 2;
				step();
				if (b.grounded)
					grounded++;
			}
			check(x(b) > 6 && near(y(b), 1.65, .01), '$shape: a body walks down steps: ${x(b)}, ${y(b)}');
			check(grounded == 180 || !Std.isOfType(shape, BoxShape), '$shape: a box grounded at each step: $grounded of 180');
		}
	}

	// A body slides around a capsule, and stands on one's top.
	static function capsules():Void {
		for (shape in SHAPES) {
			start();
			var pole = solid(new CapsuleShape3d(.3, 6), 0, 0, 3);
			// A box's flat side meets a pole head on and stops: past its middle, its edge slides around.
			var side = Std.isOfType(shape, BoxShape) ? .6 : .2;
			var b = body(shape, side, 0, 0);
			var reach = Std.isOfType(shape, BoxShape) ? 0. : .8;
			for (_ in 0...240) {
				b.velocity.set(0, 0, 3);
				step();
				var across = Math.sqrt(x(b) * x(b) + Math.pow(z(b) - 3, 2));
				if (reach > 0)
					check(across > reach - .01, '$shape: a body isn\'t inside a pole: $across');
			}
			check(z(b) > 4 && x(b) > side, '$shape: a body slides around a pole: ${x(b)}, ${z(b)}');
			pole.dispose();
		}
		start();
		solid(new CapsuleShape3d(1, 4), 0, 0, 0);
		var b = body(new SphereShape(.5), 0, 6, 0, 20);
		step(120);
		check(b.grounded && near(y(b), 2.5, .01), 'a body on a capsule\'s top rests there: ${y(b)}');
		// Its round top is ground within maxSlope, as a slope is: a body stands on it there, and slides off past it.
		b.transform.position.set(.3, 6, 0);
		step(120);
		check(b.grounded && x(b) == .3, "a body stands on a capsule's top within maxSlope");
		b.transform.position.set(1.2, 6, 0);
		step(120);
		check(y(b) < 1, 'and slides off it past: ${y(b)}');
	}

	static function queries():Void {
		start();
		var world = scene.world;
		var ray = new Ray3d();
		check(world.findColliders(0, 0, 0, 100).length == 0 && world.castRay(ray.set(0, 0, 0, 1, 0, 0), 100) == null, "an empty layer");
		var wall = solid(new BoxShape(1, 10, 10), 5, 0, 0);
		var coin = trigger(new SphereShape(.5), 2, 0, 0);
		var b = body(new SphereShape(.4), 8, 0, 0);
		b.group = 2;
		var found = world.findColliders(5, 0, 0, 20);
		check(found.length == 3 && found.indexOf(wall) >= 0 && found.indexOf(coin) >= 0 && found.indexOf(b) >= 0, "every collider in a sphere is found");
		check(world.findColliders(2.4, 0, 0, 0).length == 1 && world.findColliders(2.6, 0, 0, 0).length == 0, "at a point");
		check(world.findColliders(2.6, 0, 0, .2)[0] == coin, "by its shape");
		check(world.findColliders(5.8, 5.3, 5, .43).length == 1
			&& world.findColliders(5.8, 5.3, 5, .42).length == 0, "at an edge by the distance");
		found = world.findColliders(5, 0, 0, 20, 2, found);
		check(found.length == 1 && found[0] == b, "by its groups, into the array provided");
		check(world.findColliders(0, 0, 0, Math.NaN).length == 0
			&& world.findColliders(0, 0, 0, -1).length == 0, "a radius below 0 doesn't reach any");
		var hit = world.castRay(ray.set(0, 0, 0, 1, 0, 0), 100);
		check(hit.collider == wall && hit.point.x == 4.5 && hit.point.y == 0 && hit.normal.x == -1 && hit.normal.y == 0 && hit.distance == 4.5,
			"a ray meets the first solid and passes through a trigger");
		hit = world.castRay(ray.set(0, 0, 0, 3, 0, 0), 100);
		check(hit.distance == 4.5, "its distance in world units, whatever the direction's length");
		check(world.castRay(ray.set(0, 0, 0, 1, 0, 0), 4.4) == null, "at most to its distance");
		check(world.castRay(ray.set(0, 0, 0, 0, 0, 0), 100) == null
			&& world.castRay(ray.set(0, 0, 0, Math.NaN, 0, 0), 100) == null
			&& world.castRay(ray.set(0, 0, 0, 1, 0, 0), 0) == null
			&& world.castRay(ray.set(0, 0, 0, 1, 0, 0), Math.NaN) == null,
			"a ray without a direction or a distance doesn't meet any");
		check(world.castRay(ray.set(0, 0, 0, 1, 0, 0), Math.POSITIVE_INFINITY).collider == wall, "an infinite distance reaches");
		var out = new ColliderHit3d();
		hit = world.castRay(ray.set(10, 0, 0, -1, 0, 0), 100, out);
		check(hit == out && hit.collider == b && near(hit.point.x, 8.4) && near(hit.normal.x, 1), "a ray meets a body");
		check(world.castRay(ray.set(8, 0, 0, -1, 0, 0), 100, 2, out) == null && out.collider == b,
			"not from inside it, and the out is unchanged without a hit");
		check(world.castRay(ray.set(10, 0, 0, -1, 0, 0), 100, 1).collider == wall, "by its groups");
		b.isTrigger = true;
		check(world.castRay(ray.set(10, 0, 0, -1, 0, 0), 100).collider == wall, "a body that isn't solid is passed through");
		wall.enabled = false;
		check(world.castRay(ray.set(0, 0, 0, 1, 0, 0), 100) == null
			&& world.findColliders(5, 0, 0, 1).length == 0, "what is disabled isn't met or found");
		wall.enabled = true;
		step();
		wall.dispose();
		check(world.castRay(ray.set(0, 0, 0, 1, 0, 0), 100) == null
			&& world.findColliders(5, 0, 0, 1).length == 0, "or what was disposed since");
		// A turned one, a capsule, and a one-way one.
		var slope = solid(new BoxShape(10, 1, 10), 0, 5, 0);
		turned(slope, 0, 0, 1, Math.PI / 4);
		hit = world.castRay(ray.set(0, 0, 0, 0, 1, 0), 100);
		checkNear(hit.point.y, 5 - .5 * Math.sqrt(2), "a ray meets a turned box");
		checkNear(hit.normal.x, Math.sqrt(.5), "its normal turned");
		checkNear(hit.normal.y, -Math.sqrt(.5), "out of it");
		var pole = solid(new CapsuleShape3d(.5, 3), 0, 0, -5);
		hit = world.castRay(ray.set(0, 0, 0, 0, 0, -1), 100);
		check(hit.collider == pole && near(hit.point.z, -4.5) && near(hit.normal.z, 1), "a ray meets a capsule's side");
		hit = world.castRay(ray.set(0, 10, -5, 0, -1, 0), 100);
		check(hit.collider == pole && near(hit.point.y, 1.5) && near(hit.normal.y, 1), "and its end");
		turned(slope, 0, 0, 1, 0);
		slope.oneWay = true;
		step();
		check(world.castRay(ray.set(0, 10, 0, 0, -1, 0), 100).collider == slope && world.castRay(ray.set(0, 0, 0, 0, 1, 0), 100) == null,
			"a one-way collider is met from above alone");
		// The places are read before the first query of a step or an update.
		scene.onUpdate = _ -> {
			slope.transform.position.y = 7;
			hit = world.castRay(ray.set(0, 10, 0, 0, -1, 0), 100);
		};
		SceneLayer2dTests.frame(STEP);
		check(hit.point.y == 7.5, "a collider moved is met at its new place");
		scene.onUpdate = null;
		slope.transform.position.y = 2;
		new Collider3d(new SphereShape(1));
		check(world.castRay(ray.set(0, 10, 0, 0, -1, 0), 100).point.y == 2.5, "and after another is created");
		check(world.findColliders(0, 0, Math.NaN, 1).length == 0 && world.findColliders(Math.NaN, 0, 0, 1).length == 0,
			"a place that isn't a number doesn't reach any");
		// A collider scaled along z alone, and one moved under another node, are read again.
		var plate = solid(new BoxShape(1, 1, 1), 0, 0, 20);
		step();
		plate.transform.scale.z = 4;
		step();
		checkNear(world.castRay(ray.set(0, 0, 10, 0, 0, 1), 100).point.z, 18, "a collider scaled along z alone is read again");
		var holder = world.root.add(new Node3d());
		holder.transform.position.set(0, 0, 5);
		holder.add(plate);
		step();
		checkNear(world.castRay(ray.set(0, 0, 10, 0, 0, 1), 100).point.z, 23, "and one moved under another node");
		plate.dispose();
		// A layer that isn't in a scene.
		var apart = new SceneLayer3d();
		var c = apart.root.add(new Collider3d(new SphereShape(1)));
		check(apart.findColliders(0, 0, 0, 1)[0] == c, "a layer outside a scene is searched too");
		c.dispose();
	}

	static function frames():Void {
		start();
		var b = body(new BoxShape(1, 1, 1), 0, 0, 0);
		var order = "";
		scene.onStep = _ -> {
			order += 'step${Math.round(x(b) * 10)} ';
			b.velocity.x = 60;
		};
		SceneLayer2dTests.frame(STEP * 2);
		check(order == "step0 step10 " && near(x(b), 2, 1e-12), 'a body moves after each fixedUpdate: $order');
		SceneLayer2dTests.frame(STEP / 2);
		checkNear(b.computeDrawnPosition().x, 1.5, "and is drawn between its last two steps");
		check(near(b.computeWorldPosition().x, 2, 1e-12), "its place where it is");
		scene.paused = true;
		scene.onStep = null;
		var still = x(b);
		for (_ in 0...10)
			SceneLayer2dTests.frame(STEP);
		check(x(b) == still, "a paused scene's bodies stop");
		b.processMode = Always;
		SceneLayer2dTests.frame(STEP * 2);
		checkNear(x(b), still + 2, "but for those that run Always");
		var plate = trigger(new BoxShape(1, 1, 1), x(b) + 10, 0, 0);
		var pausable = body(new BoxShape(1, 1, 1), x(b) + 10, 0, 0);
		log = [];
		listen(pausable, "pausable");
		listen(plate, "plate");
		listen(b, "always");
		SceneLayer2dTests.frame(STEP * 10);
		check(log.indexOf("plate+always") >= 0 && log.indexOf("plate+pausable") < 0, 'a body that runs while paused touches: $log');
		logged();
		SceneLayer2dTests.frame(STEP * 10);
		check(logged().indexOf("plate-always") >= 0, "and leaves");
		scene.paused = false;
		b.processMode = Inherit;
		b.velocity.x = 0;
		SceneLayer2dTests.frame(0);
		SceneLayer2dTests.frame(STEP);
		SceneLayer2dTests.frame(STEP);
		check(logged().indexOf("pausable+plate") >= 0, "the others once it isn't");
		// A layer removed isn't stepped, and one added is.
		var second = scene.addSceneLayer(new SceneLayer3d());
		var other = second.root.add(new Body3d(new SphereShape(.5)));
		other.velocity.x = 6;
		var wall = scene.world.root.add(new Collider3d(new BoxShape(.2, 10, 10)));
		wall.transform.position.x = 2;
		for (_ in 0...60)
			SceneLayer2dTests.frame(STEP);
		checkNear(x(other), 6, "each layer's colliders are its own", .1);
		scene.removeSceneLayer(second);
		var at = x(other);
		for (_ in 0...5)
			SceneLayer2dTests.frame(STEP);
		check(x(other) == at, "a layer outside the scene isn't stepped");
		// Moved to the other layer, it meets what's there.
		other.transform.position.x = 0;
		scene.world.root.add(other);
		for (_ in 0...60)
			SceneLayer2dTests.frame(STEP);
		checkNear(x(other), 1.4, "a body moved to another layer meets its colliders", .01);
		// The children of a body follow it.
		start();
		var player = scene.world.root.add(new Body3d(new BoxShape(1, 1, 1)));
		var held = player.add(new Node3d());
		player.velocity.x = 60;
		SceneLayer2dTests.frame(STEP);
		check(near(held.computeWorldPosition().x, 1, 1e-12), "a body's children move with it");
	}

	static function crowd():Void {
		// Two bodies in one place spread.
		start();
		var a = body(new SphereShape(.5), 0, 0, 0),
			b = body(new SphereShape(.5), 0, 0, 0);
		a.pushable = b.pushable = true;
		step(30);
		var apart = Math.sqrt(Math.pow(x(a) - x(b), 2) + Math.pow(y(a) - y(b), 2) + Math.pow(z(a) - z(b), 2));
		checkNear(apart, 1, "two bodies in one place are pushed apart", .005);
		checkNear(x(a) + x(b), 0, "each by half");
		// One that isn't pushable pushes the other.
		start();
		a = body(new BoxShape(1, 1, 1), 0, 0, 0);
		b = body(new BoxShape(1, 1, 1), .4, .1, 0);
		b.pushable = true;
		step(3);
		check(x(a) == 0 && y(a) == 0 && z(a) == 0, "a body that isn't pushable isn't moved");
		checkNear(x(b), 1, "and pushes one that is out of it", .005);
		// Not through a wall, not by one it doesn't meet.
		start();
		a = body(new BoxShape(1, 1, 1), 0, 0, 0);
		b = body(new BoxShape(1, 1, 1), .4, 0, 0);
		b.pushable = true;
		solid(new BoxShape(1, 10, 10), 1.5, 0, 0);
		step(10);
		check(x(b) < .501, "a push stops at a wall");
		var pushedTo = x(b);
		b.mask = ~1;
		step(10);
		check(x(b) == pushedTo, "and a body of a group it doesn't meet doesn't push");
		// With gravity, across alone, and on the ground.
		start();
		floor(100);
		var slope = solid(new BoxShape(40, 1, 40), 30, -.5, 0);
		turned(slope, 0, 0, 1, .4);
		var group = [for (i in 0...20) body(new SphereShape(.5), i * .2 + 6, 2, i % 3 * .1, 20)];
		for (g in group)
			g.pushable = true;
		step(60);
		for (k in 0...60) {
			step();
			for (g in group)
				check(g.grounded, 'a pushed body stays on the ground: $k at ${x(g)}, ${y(g)}, ${z(g)}');
		}
		// Many that spread and come to rest.
		for (begun in ["one place", "a square", "a chase"]) {
			start();
			var bodies = [
				for (i in 0...CROWD)
					body(new SphereShape(.5), begun == "a square" ? i % 14 * .3 : 0, begun == "a square" ? Std.int(i / 14) * .3 : 0, 0)
			];
			for (b in bodies)
				b.pushable = true;
			for (k in 0...(begun == "a chase" ? 600 : 1000)) {
				if (begun == "a chase")
					for (b in bodies)
						chase(b);
				step();
			}
			var most = 0., deepest = 0.;
			var before = [for (b in bodies) [x(b), y(b), z(b)]];
			function moved(i:Int):Float
				return Math.sqrt(Math.pow(x(bodies[i]) - before[i][0],
					2) + Math.pow(y(bodies[i]) - before[i][1], 2) + Math.pow(z(bodies[i]) - before[i][2], 2));
			if (begun != "a chase") {
				step();
				for (i in 0...CROWD)
					most = Math.max(most, moved(i));
			} else {
				// Pressed on, each shakes less than a tenth of its size.
				for (_ in 0...30) {
					step();
					for (b in bodies)
						chase(b);
					for (i in 0...CROWD)
						most = Math.max(most, moved(i));
				}
			}
			for (i in 0...CROWD)
				for (k in 0...i)
					deepest = Math.max(deepest,
						1 - Math.sqrt(Math.pow(x(bodies[i]) - x(bodies[k]), 2) + Math.pow(y(bodies[i]) - y(bodies[k]), 2)
							+ Math.pow(z(bodies[i]) - z(bodies[k]), 2)));
			if (begun == "a chase") {
				check(most < .25, 'a crowd pressed on is calm: $most');
				check(deepest < .4, 'and spread: $deepest');
			} else {
				check(most < .0001, 'a crowd from $begun rests: $most');
				check(deepest < .005, 'and is spread: $deepest');
			}
		}
	}

	// A body of a chase heads for the origin.
	static function chase(b:Body3d):Void {
		var length = Math.sqrt(x(b) * x(b) + y(b) * y(b) + z(b) * z(b));
		if (length > .2)
			b.velocity.set(-x(b) / length * 3, -y(b) / length * 3, -z(b) / length * 3);
		else
			b.velocity.set(0, 0, 0);
	}

	// The bodies in a crowd: fewer on the interpreter, which is slower.
	static inline final CROWD = #if interp 40 #else 200 #end;

	static function main():Void {
		falling();
		walls();
		slopes();
		hill();
		airTimes();
		maxSlopes();
		wedges();
		seams();
		gaps();
		speeds();
		inside();
		moving();
		oneWays();
		touches();
		groups();
		shapes();
		stairs();
		capsules();
		queries();
		frames();
		crowd();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}

/** A scene with one 3D layer, and the code its steps and update call. */
class Scene3d extends Scene {
	/** Gets the scene's 3D layer, added as the scene is created. */
	public final world = new SceneLayer3d();

	/** Gets or sets the code called at each fixed step, or null. */
	public var onStep:Scene3d->Void = null;

	/** Gets or sets the code called in update, or null. */
	public var onUpdate:Scene3d->Void = null;

	/** Creates the scene and adds its layer. */
	public function new() {
		super();
		addSceneLayer(world);
	}

	override public function fixedUpdate(step:Float):Void
		if (onStep != null)
			onStep(this);

	override public function update(delta:Float):Void
		if (onUpdate != null)
			onUpdate(this);
}
