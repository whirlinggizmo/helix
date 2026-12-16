import haxe.io.Bytes;
import helix.formats.tiled.TiledMap;
import helix.gyre.Body2d;
import helix.gyre.Collider2d;
import helix.gyre.ColliderHit2d;
import helix.gyre.ColliderShape2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Node2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.TileLayer2d;
import helix.gyre.TileMap2d;
import helix.gyre.collision.Colliders2d;
import helix.gyre.collision.WorldShape2d;
import SceneLayer2dTests.Scene2d;
import helix.gyre.RectangleShape;
import helix.gyre.CircleShape;

/** Checks Gyre's 2D arcade collision (`Collider2d`, `Body2d`, `TileLayer2d.solid`, `SceneLayer2d.findColliders` and `castRay`) over the
	renderer tests' fakes: a body falling, resting, walking on flats and slopes, jumping and sliding; seams, corners and corridors; fast
	bodies; a body moved out of a solid; moving solids with bodies on them and in their way; one-way colliders; triggers, touches and the callbacks that
	change the tree; groups; turned, scaled and mirrored shapes; solid tiles with their rectangles, flips, offsets and turns, set, loaded
	again and infinite; the queries; the pause, the layers and the scene's change; a crowd; and shapes without a size. The worlds at random
	are `CollisionWorlds2dTests`. */
@:access(helix.gyre)
@:access(helix.gyre.collision)
@:access(SceneLayer2dTests)
@:access(RendererTests)
@:access(TileMap2dTests)
class Collision2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static inline final STEP = 1 / 60;

	static var scene:Scene2d;

	static function near(a:Float, b:Float, tolerance = 1e-6):Bool
		return Math.abs(a - b) <= tolerance;

	static function checkNear(value:Float, wanted:Float, message:String, tolerance = 1e-6):Void
		check(near(value, wanted, tolerance), '$message: $value, not $wanted');

	// A scene entered, empty.
	static function start():Void {
		for (collider in Colliders2d.live.copy())
			if (!collider.disposed)
				collider.dispose();
		scene = new Scene2d();
		SceneLayer2dTests.start(scene, {
			title: "collision",
			designWidth: 100,
			designHeight: 75,
			fixedStep: STEP
		});
	}

	static function step(count = 1):Void
		for (_ in 0...count)
			Colliders2d.step(scene, STEP, false);

	static function solid(shape:ColliderShape2d, x:Float, y:Float, turn = 0.):Collider2d {
		var collider = scene.world.root.add(new Collider2d(shape));
		collider.transform.position.set(x, y);
		collider.transform.rotation = turn;
		return collider;
	}

	static function trigger(shape:ColliderShape2d, x:Float, y:Float):Collider2d {
		var collider = solid(shape, x, y);
		collider.isTrigger = true;
		return collider;
	}

	static function body(shape:ColliderShape2d, x:Float, y:Float, gravity = 0.):Body2d {
		var body = scene.world.root.add(new Body2d(shape));
		body.transform.position.set(x, y);
		body.gravity = gravity;
		return body;
	}

	static function x(node:Node2d):Float
		return node.transform.position.x;

	static function y(node:Node2d):Float
		return node.transform.position.y;

	// A body that falls rests exactly on the floor, grounded each step, and jumps.
	static function falling():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)]) {
			start();
			var floor = solid(new RectangleShape(200, 20), 0, 110);
			var b = body(shape, 0, 0, 900);
			check(b.airTime == Math.POSITIVE_INFINITY, "a body that wasn't grounded has been in the air for ever");
			step();
			checkNear(b.velocity.y, 15, "gravity grows the velocity");
			checkNear(y(b), .25, "the velocity moves the body in the same step");
			check(!b.grounded && b.blockedY == 0, "a falling body isn't grounded");
			step(60);
			check(b.grounded && b.blockedY == 1 && b.blockedX == 0, "a body that fell is grounded");
			checkNear(y(b), 95, "a body rests exactly on the floor", .01);
			check(b.velocity.y == 0 && b.airTime == 0, "a grounded body doesn't fall");
			var rest = y(b);
			for (_ in 0...200) {
				step();
				check(b.grounded && y(b) == rest && x(b) == 0, "a body at rest stays exactly where it is, grounded");
			}
			b.velocity.y = -300;
			step();
			check(!b.grounded && y(b) < rest - 4 && b.airTime == Math.POSITIVE_INFINITY, "a body jumps");
			step(60);
			check(b.grounded && near(y(b), rest, .01), "and lands");
			// A jump into a ceiling ends there.
			solid(new RectangleShape(50, 10), 0, 75);
			b.velocity.y = -900;
			step();
			check(b.blockedY == -1 && near(y(b), 85, .05) && b.velocity.y == 0, 'a ceiling stops a jump: ${y(b)}');
			step(60);
			check(b.grounded, "and the body falls again");
			floor.enabled = false;
			b.maxFallSpeed = 120;
			step(100);
			check(b.velocity.y == 120 && !b.grounded && b.floor == null, "maxFallSpeed limits the fall");
			checkNear(b.airTime, 100 * STEP, "airTime counts the seconds since the ground");
		}
	}

	// A wall removes the velocity against it alone.
	static function walls():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)]) {
			start();
			solid(new RectangleShape(20, 100), 30, 0);
			var b = body(shape, 0, 0);
			b.velocity.set(300, 60);
			step(4);
			checkNear(x(b), 15, "a wall stops a body exactly", .01);
			checkNear(y(b), 4, "which slides along it");
			check(b.velocity.x == 0 && b.velocity.y == 60 && b.blockedX == 1 && !b.grounded, "only the velocity against the wall is removed");
			step();
			check(b.blockedX == 0, "a body that doesn't move into the wall isn't blocked by it");
			b.velocity.set(-300, 0);
			step();
			checkNear(x(b), 10, "a body leaves a wall freely", .01);
			// A turned wall, without gravity: along it, never faster.
			start();
			solid(new RectangleShape(200, 20), 0, 60, .4);
			b = body(shape, 0, 0);
			b.velocity.set(0, 200);
			step(60);
			var speed = Math.sqrt(b.velocity.x * b.velocity.x + b.velocity.y * b.velocity.y);
			checkNear(speed, 200 * Math.sin(.4), "a turned wall leaves the velocity along it", 1e-6);
			check(b.velocity.x > 0 && b.velocity.y > 0, "and the body slides down along it");
			// A corner stops a body, and it doesn't shake there.
			start();
			solid(new RectangleShape(20, 200), 40, 0);
			solid(new RectangleShape(200, 20), 0, 40);
			b = body(shape, 0, 0);
			for (_ in 0...60) {
				b.velocity.set(200, 300);
				step();
			}
			checkNear(x(b), 25, "a corner stops a body across", .01);
			checkNear(y(b), 25, "and down", .01);
			var restX = x(b), restY = y(b);
			b.velocity.set(200, 300);
			step();
			check(x(b) == restX && y(b) == restY, "and it doesn't shake there");
			check(b.velocity.x == 0 && b.velocity.y == 0 && b.blockedX == 1 && b.blockedY == 1 && b.grounded, "both velocities removed");
			// Out of the corner along either wall.
			b.velocity.set(0, -60);
			step();
			checkNear(y(b), restY - 1, "a body leaves a corner freely");
		}
	}

	// A body stands still on a slope of up to 45 degrees and slides down a steeper one.
	static function slopes():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)])
			for (turn in [-Math.PI / 4, -.5, -.1, .1, .5, Math.PI / 4, .9, -.9, 1.2]) {
				start();
				solid(new RectangleShape(400, 40), 0, 60, turn);
				var b = body(shape, 0, 0, 900);
				b.velocity.y = 100;
				step(60);
				if (Math.abs(turn) < .8) {
					check(b.grounded, 'a body stands on a slope of $turn');
					var restX = x(b), restY = y(b);
					check(restX == 0, 'and landed straight down on it: $restX');
					for (_ in 0...100) {
						step();
						check(b.grounded && b.airTime == 0 && x(b) == restX && y(b) == restY && b.velocity.y == 0 && b.velocity.x == 0,
							'it stays there, $turn');
					}
					// Walking up and down it stays on it, at its speed.
					for (way in [60., -60.])
						for (_ in 0...30) {
							var fromX = x(b), fromY = y(b);
							b.velocity.x = way;
							step();
							var dx = x(b) - fromX, dy = y(b) - fromY;
							checkNear(Math.sqrt(dx * dx + dy * dy), 1, 'it walks at its speed on $turn', .01);
							check(dx * way > 0 && b.grounded && b.velocity.x == way && b.blockedX == 0 && b.airTime == 0, 'it walks on $turn, grounded');
						}
				} else {
					check(!b.grounded && y(b) > 40 && x(b) * turn > 0, 'a body slides down a steep slope of $turn: ${x(b)}, ${y(b)}');
				}
			}
		// A steep slope stops a walk as a wall does: it isn't climbed.
		for (turn in [-1., -1.3]) {
			start();
			solid(new RectangleShape(400, 20), 0, 110);
			solid(new RectangleShape(200, 200), 150, 100, turn);
			var b = body(new RectangleShape(10, 10), -100, 95, 900);
			for (_ in 0...300) {
				b.velocity.x = 300;
				step();
				check(y(b) < 95.1 && y(b) > 94.9 && b.grounded, 'a body at a steep slope stays on the floor: ${y(b)}');
			}
			check(b.blockedX == 1 && b.velocity.x == 0, "and it is blocked there");
			// A jump against it doesn't climb either.
			var highest = 95.;
			for (_ in 0...200) {
				b.velocity.x = 300;
				step();
				highest = Math.min(highest, y(b));
			}
			check(highest > 94.9, "walking on against it never rises");
		}
		// Between two steep slopes a body rests, grounded, and jumps.
		start();
		solid(new RectangleShape(400, 20), 60, 60, -1.2);
		solid(new RectangleShape(400, 20), -60, 60, 1.2);
		var wedged = body(new RectangleShape(10, 10), 3, 0, 900);
		step(120);
		var wedgedY = y(wedged);
		for (_ in 0...20) {
			step();
			check(wedged.grounded && near(y(wedged), wedgedY, .1), 'a body between two steep slopes rests, grounded: ${y(wedged)}');
		}
		wedged.velocity.y = -200;
		step(3);
		check(!wedged.grounded && y(wedged) < wedgedY - 8, "and jumps");
		// A jump onto a steep slope slides back down, whatever it presses.
		start();
		solid(new RectangleShape(400, 20), 0, 110);
		solid(new RectangleShape(400, 20), 100, 0, -1);
		var b = body(new RectangleShape(10, 10), 0, 95, 900);
		b.velocity.y = -200;
		for (_ in 0...200) {
			b.velocity.x = 300;
			step();
		}
		check(b.grounded && y(b) > 94, 'a steep slope isn\'t climbed by pressing on: ${y(b)}');
	}

	// A body walks over a flat, up a slope, over its top and down the other side, grounded at each step.
	static function hill():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)])
			for (speed in [30., 60, 180, 600]) {
				start();
				solid(new RectangleShape(1000, 20), 0, 110);
				// Two slopes of 40 degrees that meet at 0, 60.
				solid(new RectangleShape(200, 20), -70.042, 132.07, -.7);
				solid(new RectangleShape(200, 20), 70.042, 132.07, .7);
				var b = body(shape, -200, 80, 900);
				step(30);
				check(b.grounded, "it landed");
				var highest = 1000., steps = 0;
				for (way in [1, -1]) {
					while (x(b) * way < 200 && steps++ < 5000) {
						b.velocity.x = speed * way;
						step();
						check(b.grounded && b.blockedX == 0 && b.velocity.x == speed * way && b.velocity.y == 0 && b.airTime == 0,
							'a body over a hill at $speed is grounded at ${x(b)}, ${y(b)}: ${b.grounded}, ${b.blockedX}');
						highest = Math.min(highest, y(b));
					}
					check(steps < 5000, "it passes over the hill");
					checkNear(y(b), 95, "to the floor", .05);
				}
				check(highest < 60, 'over the top: $highest');
			}
		// Off a ledge, a body falls from rest.
		start();
		solid(new RectangleShape(100, 20), 0, 110);
		var b = body(new RectangleShape(10, 10), 0, 90, 900);
		step(20);
		while (b.grounded) {
			b.velocity.x = 200;
			step();
		}
		check(x(b) > 54 && x(b) < 60 && y(b) < 96 && b.velocity.y < 16, 'a body leaves a ledge without falling fast: ${b.velocity.y}');
	}

	// airTime: the seconds since a body walked off the ground, infinite from a jump until the body is grounded again.
	static function airTimes():Void {
		final INFINITE = Math.POSITIVE_INFINITY;
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)]) {
			// Walked off a ledge, it counts, and a late jump ends it.
			start();
			solid(new RectangleShape(100, 20), 0, 110);
			solid(new RectangleShape(1000, 20), 0, 210);
			var b = body(shape, 30, 95, 900);
			step(5);
			check(b.grounded && b.airTime == 0, "a grounded body's airTime is 0");
			var steps = 0;
			while (b.grounded && steps++ < 100) {
				b.velocity.x = 60;
				step();
			}
			b.velocity.x = 0;
			check(b.velocity.y >= 0, "a body that walked off a ledge doesn't move up");
			checkNear(b.airTime, STEP, "airTime counts from the step that walked off the ground", 1e-12);
			step(2);
			checkNear(b.airTime, 3 * STEP, "and each step after", 1e-12);
			check(b.airTime < .1, "so a late jump is allowed");
			b.velocity.y = -300;
			check(b.airTime == INFINITE, "a jump in the air ends it at once");
			var fell = false;
			while (!b.grounded && steps++ < 400) {
				step();
				if (b.velocity.y > 0)
					fell = true;
				check(b.grounded || b.airTime == INFINITE, "until the body is grounded again, past the top of the jump");
			}
			check(fell && b.grounded && b.airTime == 0 && near(y(b), 195, .01), 'and it is 0 once the body lands: ${y(b)}');
			// From the ground.
			b.velocity.y = -300;
			check(b.airTime == INFINITE, "a jump from the ground ends it at once");
			step();
			check(!b.grounded && b.airTime == INFINITE, "and the step leaves the body in the air");
			while (!b.grounded && steps++ < 800) {
				step();
				check(b.grounded || b.airTime == INFINITE, "a jump from the ground is in the air until it lands");
			}
			check(b.grounded && b.airTime == 0, "and lands");
			// A ceiling stops the jump at once: still a jump.
			solid(new RectangleShape(40, 10), x(b), y(b) - 10);
			b.velocity.y = -300;
			step();
			check(b.blockedY == -1 && b.velocity.y == 0 && !b.grounded && b.airTime == INFINITE, 'a jump stopped at once by a ceiling ends it: ${b.airTime}');
			step(5);
			check(b.grounded && b.airTime == 0, "and the body is grounded again");
			// Rising on a moving platform isn't a jump.
			start();
			var lift = solid(new RectangleShape(60, 10), 0, 100);
			b = body(shape, 0, 80, 900);
			step(40);
			for (_ in 0...20) {
				lift.transform.position.y -= 3;
				step();
				check(b.grounded && b.airTime == 0, "a body rising on a platform is grounded");
			}
			lift.enabled = false;
			step();
			checkNear(b.airTime, STEP, "off it, the seconds count", 1e-12);
			// Walking up a slope and off its top isn't either.
			start();
			solid(new RectangleShape(1000, 20), 0, 110);
			solid(new RectangleShape(100, 10), 0, 60, -.4);
			b = body(shape, 0, 20, 900);
			step(60);
			check(b.grounded, "a body landed on a slope");
			steps = 0;
			while (b.grounded && steps++ < 200) {
				b.velocity.x = 60;
				step();
				check(b.grounded == (b.airTime == 0), "walking up it, it is grounded");
			}
			checkNear(b.airTime, STEP, "walking up a slope and off its top isn't a jump", 1e-12);
		}
		// Read in update at several frames a step and at several steps a frame, a jump pressed each frame passes once the body is in the air
		// only as a late jump.
		for (seconds in [STEP / 4, STEP * 3]) {
			start();
			solid(new RectangleShape(100, 20), 0, 110);
			solid(new RectangleShape(1000, 20), 0, 210);
			var b = body(new RectangleShape(10, 10), 0, 95, 900);
			for (_ in 0...30)
				SceneLayer2dTests.frame(STEP);
			var jumps = 0, airJumps = 0, highest = 95.;
			scene.onUpdate = _ -> {
				highest = Math.min(highest, y(b));
				if (b.airTime < .1) {
					jumps++;
					if (!b.grounded)
						airJumps++;
					b.velocity.y = -300;
				}
			};
			for (_ in 0...Math.round(3 / seconds))
				SceneLayer2dTests.frame(seconds);
			check(jumps > 3 && airJumps == 0 && highest < 50, 'a jump pressed each frame is one jump at a time, $seconds: $jumps, $airJumps, $highest');
			// Off a ledge, the late jump alone.
			var landed = false;
			scene.onUpdate = _ -> {
				b.velocity.x = landed ? 0 : 60;
				if (b.airTime < .1 && !b.grounded) {
					airJumps++;
					b.velocity.y = -300;
				}
				if (airJumps > 0 && b.grounded)
					landed = true;
			};
			for (_ in 0...Math.round(4 / seconds))
				SceneLayer2dTests.frame(seconds);
			check(landed && airJumps == 1 && near(y(b), 195, .01), 'a late jump pressed each frame passes once, $seconds: $airJumps, ${y(b)}');
			scene.onUpdate = null;
		}
	}

	// maxSlope: the steepest ground a body walks on.
	static function maxSlopes():Void {
		start();
		var b = body(new RectangleShape(10, 10), 0, 0);
		check(b.maxSlope == Math.PI / 4, "45 degrees by default");
		for (pair in [
			[-1., 0.],
			[2, Math.PI / 2],
			[Math.POSITIVE_INFINITY, Math.PI / 2],
			[Math.NaN, 0],
			[Math.NEGATIVE_INFINITY, 0],
			[.3, .3]
		]) {
			b.maxSlope = pair[0];
			check(b.maxSlope == pair[1], 'maxSlope ${pair[0]} is ${b.maxSlope}, clamped to ${pair[1]}');
		}
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)])
			for (row in [
				[0., 0., 1.],
				[0, .05, 0],
				[0, -.05, 0],
				[.5, .5, 1],
				[.5, -.5, 1],
				[.5, .52, 0],
				[Math.PI / 4, Math.PI / 4 + .001, 0],
				[Math.PI / 4, -Math.PI / 4 - .001, 0],
				[1.2, 1.1, 1],
				[1.2, -1.1, 1],
				[1.2, 1.25, 0],
				[Math.PI / 2, 1.5, 1],
				[3, -1.5, 1]
			]) {
				var slope = row[0], turn = row[1], stands = row[2] == 1;
				start();
				solid(new RectangleShape(400, 40), 0, 60, turn);
				b = body(shape, 0, 0, 900);
				b.maxSlope = slope;
				step(90);
				if (stands) {
					check(b.grounded, 'a body of maxSlope $slope stands on a slope of $turn');
					var restX = x(b), restY = y(b);
					step(10);
					check(b.grounded && x(b) == restX && y(b) == restY, 'and stays there, $slope, $turn: ${x(b) - restX}, ${y(b) - restY}, ${b.grounded}');
					for (way in [30., -30.])
						for (_ in 0...10) {
							var fromX = x(b), fromY = y(b);
							b.velocity.x = way;
							step();
							var dx = x(b) - fromX, dy = y(b) - fromY;
							checkNear(Math.sqrt(dx * dx + dy * dy), .5, 'it walks at its speed on $turn, of maxSlope $slope', .01);
							check(b.grounded, 'grounded, $slope, $turn');
						}
				} else
					check(!b.grounded && x(b) * turn > 0, 'a body of maxSlope $slope slides down a slope of $turn: ${x(b)}, ${y(b)}');
			}
		// A one-way collider's 45 degrees are its own.
		start();
		var ledge = solid(new RectangleShape(400, 10), 0, 60, 1);
		ledge.oneWay = true;
		b = body(new RectangleShape(10, 10), 0, 0, 900);
		b.maxSlope = 1.2;
		step(60);
		check(y(b) > 100, "a one-way collider steeper than 45 degrees doesn't stop a body that walks on it");
		start();
		ledge = solid(new RectangleShape(400, 10), 0, 60, .3);
		ledge.oneWay = true;
		b = body(new RectangleShape(10, 10), 0, 0, 900);
		b.maxSlope = 0;
		for (k in 0...40) {
			step();
			var above = x(b) * Math.sin(.3) - (y(b) - 60) * Math.cos(.3);
			check(above > 5 + 5 * (Math.cos(.3) + Math.sin(.3)) - .05,
				'and one within 45 degrees stops a body of maxSlope 0, which slides down it: $k, $above');
		}
		check(!b.grounded && x(b) > 0, "it slides down");
	}

	// Floors of many pieces, at every speed, never catch a body.
	static function seams():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)])
			for (turn in [0., .3, -.3])
				for (speed in [17., 60, 333, 1000]) {
					start();
					var floor = scene.world.root.add(new Node2d());
					floor.transform.position.set(.3, 60.1);
					floor.transform.rotation = turn;
					for (i in -60...60) {
						var piece = floor.add(new Collider2d(new RectangleShape(16, 16)));
						piece.transform.position.x = i * 16 + .1;
					}
					var b = body(shape, 0, 0, 900);
					step(60);
					check(b.grounded, "it landed on the pieces");
					var began = x(b);
					for (way in [1, -1])
						for (_ in 0...40) {
							b.velocity.x = speed * way;
							step();
							check(b.grounded && b.blockedX == 0 && b.velocity.x == speed * way,
								'a body catches on a seam at ${x(b)}, speed $speed, turned $turn');
						}
					checkNear(x(b), began, "to and fro", .5);
					// Without gravity, sliding along a wall pressed on.
					b.gravity = 0;
					for (_ in 0...40) {
						b.velocity.set(speed, 400);
						step();
					}
					var along = (speed * Math.cos(turn) + 400 * Math.sin(turn)) * Math.cos(turn) * 40 * STEP;
					checkNear(x(b), began + along, 'it slides along the pieces pressed on, speed $speed, turned $turn', .6);
				}
		// Landing on them moving across isn't stopped either.
		for (k in 0...200) {
			start();
			for (i in -10...40)
				solid(new RectangleShape(16, 16), i * 16, 60);
			var b = body(new RectangleShape(10, 10), k * .083, 20, 900);
			for (_ in 0...40) {
				b.velocity.x = 60;
				step();
				check(b.blockedX == 0 && b.velocity.x == 60, 'a landing on a seam catches: $k');
			}
		}
		// A wall of pieces slid down.
		start();
		for (i in -10...40)
			solid(new RectangleShape(16, 16), 60, i * 16);
		var b = body(new RectangleShape(10, 10), 40, 0, 900);
		for (_ in 0...60) {
			b.velocity.x = 100;
			step();
			check(!b.grounded, 'a wall of pieces isn\'t a ledge at ${y(b)}');
		}
		check(y(b) > 400, "a body falls along a wall of pieces");
	}

	// A body exactly as large as a gap passes through, and one larger doesn't; bodies don't squeeze between touching corners.
	static function gaps():Void {
		start();
		solid(new RectangleShape(400, 20), 0, -18);
		solid(new RectangleShape(400, 20), 0, 18);
		var b = body(new RectangleShape(16, 16), -300, 0);
		for (_ in 0...60) {
			b.velocity.x = 600;
			step();
		}
		checkNear(x(b), 300, "a body passes through a corridor exactly its size", 1);
		checkNear(y(b), 0, "straight", .01);
		// Into a shaft exactly its size.
		start();
		solid(new RectangleShape(20, 100), -18, 100);
		solid(new RectangleShape(20, 100), 18, 100);
		b = body(new RectangleShape(16, 16), 0, 0, 900);
		step(60);
		check(y(b) > 160, 'a body falls into a shaft exactly its size: ${y(b)}');
		start();
		solid(new RectangleShape(400, 20), 0, -17.9);
		solid(new RectangleShape(400, 20), 0, 18);
		b = body(new RectangleShape(16, 16), -300, .05);
		for (_ in 0...60) {
			b.velocity.x = 600;
			step();
		}
		checkNear(x(b), -208, "a body larger than a corridor doesn't enter", .05);
		// Two blocks that touch at a corner.
		for (shape in [new RectangleShape(4, 4), new CircleShape(2), new RectangleShape(1, 1)])
			for (angle in 0...16) {
				start();
				solid(new RectangleShape(40, 40), -20, -20);
				solid(new RectangleShape(40, 40), 20, 20);
				b = body(shape, 14, -14);
				for (_ in 0...100) {
					b.velocity.set(-400 + angle * 11, 400 - angle * 3);
					step();
				}
				check(x(b) > -.5 && y(b) < .5, 'a body doesn\'t pass between two corners: ${x(b)}, ${y(b)}');
			}
	}

	// A body doesn't pass through a thin wall at any speed.
	static function speeds():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5), new RectangleShape(.1, .1)])
			for (turn in [0., .5])
				for (speed in [100., 1e3, 1e4, 1e5, 1e6, 1e8, 1e12]) {
					start();
					solid(new RectangleShape(.5, 400), 100, 0, turn);
					var b = body(shape, 0, 0);
					b.velocity.x = speed;
					step(speed < 1e3 ? 60 : 12);
					check((x(b) - 100) * Math.cos(turn) + y(b) * Math.sin(turn) < 0, 'a body at $speed is stopped by a thin wall, turned $turn: ${x(b)}');
				}
		// Down a floor of tiles.
		for (speed in [1e3, 1e5, 1e7]) {
			start();
			var tiles = tileWorld(["....", "....", "....", "####"]);
			var b = body(new RectangleShape(4, 4), 20, -900);
			b.velocity.y = speed;
			step(speed < 1e4 ? 100 : 3);
			checkNear(y(b), 28, 'a body at $speed is stopped by tiles', .01);
		}
	}

	// A body placed inside a solid is moved out the shortest way.
	static function inside():Void {
		for (place in [
			[0., -18., 0., -25.],
			[0., 18., 0., 25.],
			[-30., 0., -45., 0.],
			[32., 3., 45., 3.],
			[-44., -24., -44., -25.]
		]) {
			start();
			solid(new RectangleShape(80, 40), 0, 0);
			var b = body(new RectangleShape(10, 10), place[0], place[1]);
			step();
			checkNear(x(b), place[2], 'a body at $place is moved out across', .01);
			checkNear(y(b), place[3], 'a body at $place is moved out down', .01);
		}
		start();
		solid(new CircleShape(20), 0, 0);
		var b = body(new CircleShape(5), 3, 4);
		step();
		checkNear(x(b), 15, "a circle out of a circle", .01);
		checkNear(y(b), 20, "along the line of their middles", .01);
		// Out of a turned rectangle along its normals, whichever side is nearest.
		for (turn in [.5, -1.2, 2.5])
			for (side in 0...4) {
				start();
				solid(new RectangleShape(80, 40), 0, 0, turn);
				var angle = turn + side * Math.PI / 2,
					half = side % 2 == 0 ? 40 : 20;
				b = body(new CircleShape(5), Math.cos(angle) * (half + 2), Math.sin(angle) * (half + 2));
				step();
				checkNear(x(b), Math.cos(angle) * (half + 5), 'out of a turned rectangle across, $turn, $side', .01);
				checkNear(y(b), Math.sin(angle) * (half + 5), 'and down, $turn, $side', .01);
				start();
				solid(new RectangleShape(80, 40), 0, 0, turn);
				var reach = half + 5 * (Math.abs(Math.cos(angle)) + Math.abs(Math.sin(angle)));
				b = body(new RectangleShape(10, 10), Math.cos(angle) * (reach - 2), Math.sin(angle) * (reach - 2));
				step();
				checkNear(x(b), Math.cos(angle) * reach, 'a box out of it across, $turn, $side', .05);
				checkNear(y(b), Math.sin(angle) * reach, 'and down, $turn, $side', .05);
			}
		// Out of a floor of pieces, up, though the nearest side is another piece's.
		start();
		for (i in -5...5)
			solid(new RectangleShape(16, 16), i * 16, 60);
		b = body(new RectangleShape(10, 10), 5, 50, 900);
		step(2);
		check(b.grounded && near(y(b), 47, .05), 'a body is moved out of a floor of pieces: ${x(b)}, ${y(b)}');
		// Between a solid and a wall, it isn't moved out through the wall.
		start();
		solid(new RectangleShape(40, 40), 0, 0);
		solid(new RectangleShape(1, 100), 21.5, 0);
		b = body(new RectangleShape(10, 10), 15.2, 0);
		step(5);
		check(x(b) < 21, 'a body isn\'t moved out through another wall: ${x(b)}');
		// Deep inside tiles.
		start();
		tileWorld([
			"........",
			"########",
			"########",
			"########",
			"########",
			"########",
			"########"
		]);
		b = body(new RectangleShape(8, 8), 40, 35);
		step();
		checkNear(y(b), 6, "a body deep inside tiles is moved out", .01);
		checkNear(x(b), 40, "straight up", .01);
		// Out of tiles by the sides that other tiles don't adjoin, though another is nearer.
		for (place in [
			[2., 14., -4., 14.],
			[8., 14., 14., 14.],
			[8., 16., 14., 16.],
			[2., 16., -4., 16.]
		]) {
			start();
			tileWorld(["#.", "#.", "#."]);
			b = body(new RectangleShape(8, 8), place[0], place[1]);
			step();
			checkNear(x(b), place[2], 'out of a wall of tiles across, $place', .01);
			checkNear(y(b), place[3], 'and not along it, $place', .01);
		}
		for (place in [[14., 2., 14., -4.], [14., 8., 14., 14.], [16., 8., 16., 14.]]) {
			start();
			tileWorld(["###", "..."]);
			b = body(new RectangleShape(8, 8), place[0], place[1]);
			step();
			checkNear(x(b), place[2], 'out of a row of tiles, not along it, $place', .01);
			checkNear(y(b), place[3], 'and down or up, $place', .01);
		}
		// A one-way solid doesn't move it out.
		start();
		solid(new RectangleShape(80, 40), 0, 0).oneWay = true;
		b = body(new RectangleShape(10, 10), 0, 0);
		step(3);
		check(x(b) == 0 && y(b) == 0, "a body inside a one-way collider stays");
	}

	// Solids that the application moves move the bodies on them and push those in their way.
	static function moving():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)]) {
			start();
			var platform = solid(new RectangleShape(100, 10), 0, 100);
			var b = body(shape, 10, 80, 900);
			step(40);
			check(b.grounded && b.floor == platform, "it landed on the platform");
			// Across, up, down and fast.
			for (by in [
				[2., 0.],
				[-3., 0.],
				[0., -4.],
				[0., 4.],
				[5., -7.],
				[-30., 20.],
				[0., 25.],
				[0., -25.]
			])
				for (_ in 0...10) {
					platform.transform.position.x += by[0];
					platform.transform.position.y += by[1];
					step();
					check(b.grounded && b.floor == platform, 'a platform moves a body on it by $by');
					checkNear(x(b), x(platform) + 10, 'across with it, by $by', .01);
					checkNear(y(b), y(platform) - 10, 'on it, by $by', .02);
				}
			// Turning, the body stays on it.
			for (_ in 0...30) {
				platform.transform.rotation += .01;
				step();
				check(b.grounded, "a turning platform has a body stay on it");
			}
			// Stopped, it doesn't move the body.
			var restX = x(b), restY = y(b);
			step(5);
			check(x(b) == restX && y(b) == restY && b.grounded, 'a platform that stopped doesn\'t move a body on it: ${x(b) - restX}, ${y(b) - restY}');
			// Under a node that moves.
			var mover = scene.world.root.add(new Node2d());
			start();
			mover = scene.world.root.add(new Node2d());
			var lift = mover.add(new Collider2d(new RectangleShape(100, 10)));
			lift.transform.position.y = 50;
			b = body(shape, 0, 20, 900);
			step(40);
			mover.transform.position.x += 3;
			step();
			checkNear(x(b), 3, "a platform under a moved node moves a body on it", .01);
			// At most to a wall.
			solid(new RectangleShape(10, 200), 60, 0);
			for (_ in 0...30) {
				mover.transform.position.x += 3;
				step();
			}
			checkNear(x(b), 50, "a body on a platform is stopped by a wall", .01);
		}
		// Pushed across by a wall, at any speed.
		for (speed in [1., 5, 30, 300]) {
			start();
			var wall = solid(new RectangleShape(10, 100), 0, 0);
			var b = body(new RectangleShape(10, 10), 10, 20);
			step();
			for (k in 1...5) {
				wall.transform.position.x += speed;
				step();
				checkNear(x(b), 10 + speed * k, 'a wall pushes a body by $speed', .02);
				checkNear(y(b), 20, "straight");
			}
			// Back, it leaves it.
			wall.transform.position.x -= speed;
			step();
			checkNear(x(b), 10 + speed * 4, "and doesn't pull it", .02);
		}
		// Each way.
		for (way in [[-1, 0], [0, 1], [0, -1]]) {
			start();
			var wall = solid(new RectangleShape(60, 60), 0, 0);
			var b = body(new RectangleShape(10, 10), way[0] * 35., way[1] * 35.);
			step();
			wall.transform.position.set(way[0] * 200, way[1] * 200);
			step();
			checkNear(x(b), way[0] * 235, 'a wall pushes a body by $way', .02);
			checkNear(y(b), way[1] * 235, 'and down, by $way', .02);
		}
		// Pushed against a wall, it isn't pushed through.
		start();
		var wall = solid(new RectangleShape(10, 100), 0, 0);
		solid(new RectangleShape(1, 400), 50, 0);
		var b = body(new RectangleShape(10, 10), 15, 0);
		for (_ in 0...60) {
			wall.transform.position.x += 2;
			step();
			check(x(b) < 50 || x(wall) > 60, 'a pushed body isn\'t pushed through a wall: ${x(b)}');
			if (x(wall) > 60)
				break;
		}
		check(x(b) < 50, "or moved out through it");
		// A platform rising from below lifts a body that wasn't on it.
		start();
		var platform = solid(new RectangleShape(100, 10), 0, 100);
		b = body(new RectangleShape(10, 10), 0, 50);
		for (_ in 0...10) {
			platform.transform.position.y -= 20;
			step();
		}
		checkNear(y(b), y(platform) - 10, "a rising platform lifts a body", .02);
		// A platform that begins to be tested elsewhere doesn't sweep the bodies between.
		start();
		wall = solid(new RectangleShape(10, 100), 0, 0);
		b = body(new RectangleShape(10, 10), 50, 0);
		step();
		wall.enabled = false;
		step();
		wall.transform.position.x = 100;
		wall.enabled = true;
		step();
		check(x(b) == 50, "a solid placed elsewhere while disabled doesn't push");
	}

	// One-way colliders stop a body that lands on them from above.
	static function oneWays():Void {
		for (shape in [new RectangleShape(10, 10), new CircleShape(5)]) {
			start();
			solid(new RectangleShape(400, 20), 0, 110);
			var ledge = solid(new RectangleShape(100, 8), 0, 60);
			ledge.oneWay = true;
			var b = body(shape, 0, 90, 900);
			step(20);
			b.velocity.y = -400;
			var top = 100.;
			for (_ in 0...80) {
				step();
				top = Math.min(top, y(b));
			}
			check(top < 10 && b.grounded, "a body jumps up through a one-way collider");
			checkNear(y(b), 51, "and lands on it", .02);
			// Walking across it and through its side.
			b.velocity.x = 0;
			b.transform.position.y += 4;
			step(30);
			checkNear(y(b), 95, "a body placed a little down falls through", .02);
			start();
			ledge = solid(new RectangleShape(100, 60), 0, 0);
			ledge.oneWay = true;
			b = body(shape, -100, 0);
			for (_ in 0...30) {
				b.velocity.x = 600;
				step();
				check(b.blockedX == 0, "a one-way collider's side isn't a wall");
			}
			// A jump that doesn't clear it.
			start();
			solid(new RectangleShape(400, 20), 0, 110);
			ledge = solid(new RectangleShape(100, 8), 0, 60);
			ledge.oneWay = true;
			b = body(shape, 0, 90, 900);
			step(20);
			b.velocity.y = -260;
			step(100);
			checkNear(y(b), 95, "a body that didn't clear it falls back", .02);
			// A turned one.
			start();
			ledge = solid(new RectangleShape(200, 8), 0, 60, .5);
			ledge.oneWay = true;
			b = body(shape, 0, 0, 900);
			step(60);
			check(b.grounded && y(b) < 60, "a turned one-way collider is landed on");
			b.velocity.y = -10;
			ledge.transform.rotation = 1.2;
			step(100);
			check(y(b) > 200, 'one turned steeply isn\'t, by its long sides: ${y(b)}');
			// One that rises lifts a body above it, and passes one in it.
			start();
			ledge = solid(new RectangleShape(100, 8), 0, 100);
			ledge.oneWay = true;
			b = body(shape, 0, 50);
			var side = body(shape, 20, 98);
			for (_ in 0...5) {
				ledge.transform.position.y -= 12;
				step();
			}
			checkNear(y(b), 31, "a rising one-way collider lifts a body", .05);
			check(y(side) == 98, "and passes one it overlaps");
		}
	}

	// A log of the callbacks.
	static var log:Array<String>;

	static function logged():String {
		var text = log.join(" ");
		log = [];
		return text;
	}

	static function listen(collider:Collider2d, name:String):Void {
		collider.name = name;
		collider.onEnter = other -> log.push('$name+${other.name}');
		collider.onExit = other -> log.push('$name-${other.name}');
	}

	static function touches():Void {
		log = [];
		start();
		var coin = trigger(new CircleShape(5), 50, 0);
		var b = body(new RectangleShape(10, 10), 0, 0);
		listen(coin, "coin");
		listen(b, "body");
		step();
		check(logged() == "", "a touch hasn't begun");
		b.transform.position.x = 42;
		step();
		check(logged() == "body+coin coin+body", "a body in a trigger has touched it, both called");
		step(3);
		check(logged() == "", "once");
		b.transform.position.x = 0;
		step();
		check(logged() == "body-coin coin-body", "and ended as it leaves");
		// Through it in one step.
		b.velocity.x = 6000;
		step();
		check(x(b) == 100 && logged() == "body+coin coin+body", "a body that passes through a trigger in one step has touched it");
		b.velocity.x = 0;
		step();
		check(logged() == "body-coin coin-body", "and left it the step after");
		// Beside it isn't touching.
		b.transform.position.x = 40;
		step();
		check(logged() == "", "a body flush with a trigger doesn't touch it");
		// Disabled, removed, disposed.
		b.transform.position.x = 50;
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
		var pad = trigger(new RectangleShape(50, 50), 50, 0);
		listen(pad, "pad");
		step();
		logged();
		b.dispose();
		step();
		check(logged() == "pad-body", "of a body disposed, the trigger is called");
		step(2);
		check(logged() == "" && Colliders2d.live.indexOf(b) < 0, "once");

		// A solid touches a body that rests against it.
		start();
		var floor = solid(new RectangleShape(100, 20), 0, 60);
		b = body(new RectangleShape(10, 10), 0, 0, 900);
		listen(floor, "floor");
		listen(b, "body");
		step(60);
		check(logged() == "body+floor floor+body", "a solid landed on is touched");
		step(60);
		check(logged() == "", "and stays so");
		b.velocity.y = -200;
		step(5);
		check(logged() == "body-floor floor-body", "until the body jumps");
		step(60);
		logged();
		// A bullet that meets a wall and is disposed in the same step.
		start();
		var wall = solid(new RectangleShape(10, 100), 50, 0);
		var bullet = body(new CircleShape(1), 0, 0);
		bullet.velocity.x = 6000;
		listen(wall, "wall");
		listen(bullet, "bullet");
		bullet.onEnter = other -> {
			log.push("hit " + other.name);
			bullet.dispose();
		};
		step();
		check(logged() == "hit wall wall+bullet", "a callback may dispose its own body, and the wall's is called");
		step(2);
		check(logged() == "wall-bullet", "and of its end");

		// A solid met on the way and left in the same step is touched too.
		start();
		wall = solid(new RectangleShape(20, 4), 50, 0, .5);
		b = body(new CircleShape(1), 0, 0);
		listen(b, "body");
		wall.name = "wall";
		b.velocity.x = 12000;
		step();
		check(logged() == "body+wall" && x(b) > 100, 'a wall met on the way is touched: ${x(b)}');

		// Two bodies touch, and don't stop each other.
		start();
		var first = body(new CircleShape(5), 0, 0),
			second = body(new CircleShape(5), 50, 0);
		listen(first, "first");
		listen(second, "second");
		first.velocity.x = 300;
		step(9);
		check(logged() == "first+second second+first", "bodies that overlap touch");
		step(8);
		check(logged() == "first-second second-first" && x(first) == 85, "and pass through each other");
		second.velocity.x = -6000;
		second.transform.position.x = 150;
		step();
		check(logged() == "first+second second+first", "a fast body touches one it passed");
		// Two that aren't bodies don't.
		start();
		var one = trigger(new CircleShape(5), 0, 0),
			two = solid(new CircleShape(5), 3, 0);
		listen(one, "one");
		listen(two, "two");
		step(3);
		check(logged() == "", "two colliders that aren't bodies don't touch");
		// A collider under a body doesn't meet it, and meets others.
		b = body(new RectangleShape(10, 10), 100, 0);
		listen(b, "body");
		var shield = b.add(new Collider2d(new RectangleShape(30, 30)));
		listen(shield, "shield");
		b.velocity.x = 60;
		step(30);
		checkNear(x(b), 130, "a body isn't stopped by a collider under it");
		check(logged() == "", "and doesn't touch it");
		var enemy = body(new CircleShape(5), 160, 0);
		listen(enemy, "enemy");
		step(20);
		check(StringTools.startsWith(logged(), "enemy+shield shield+enemy"), "a collider under a body meets another body");

		// A trigger under a body is where the body moved to.
		start();
		b = body(new RectangleShape(10, 10), 0, 0);
		var reach = b.add(new Collider2d(new CircleShape(4)));
		reach.transform.position.y = 50;
		reach.isTrigger = true;
		enemy = body(new CircleShape(4), 100, 50);
		var hits = 0;
		reach.onEnter = other -> if (other == enemy) hits++;
		b.velocity.x = 6000;
		step();
		check(hits == 1, "a trigger under a body touches where the body moved in the step");

		// Downward as fast, and back.
		start();
		coin = trigger(new CircleShape(5), 0, 50);
		b = body(new RectangleShape(10, 10), 0, 0);
		listen(coin, "coin");
		for (way in [6000., -6000]) {
			b.velocity.y = way;
			step();
			check(logged() == "coin+" + (b.name), "a body that passes through a trigger up or down has touched it");
			b.velocity.y = 0;
			step();
			logged();
		}
		// A trigger that moves doesn't push.
		for (_ in 0...5) {
			coin.transform.position.y -= 10;
			step();
		}
		check(x(b) == 0 && near(y(b), 0), 'a trigger that moves doesn\'t push a body: ${x(b)}, ${y(b)}');
		logged();

		// Callbacks that change the world.
		start();
		b = body(new RectangleShape(10, 10), 0, 0);
		b.name = "body";
		var coins = [for (i in 0...4) trigger(new CircleShape(5), i, 0)];
		var count = 0;
		for (c in coins)
			c.onEnter = _ -> {
				count++;
				for (other in coins)
					if (other != c)
						other.dispose();
				solid(new RectangleShape(5, 5), 300, 300);
				b.transform.position.x = 100;
			};
		step();
		check(count == 1, "a collider disposed by a callback isn't called any more");
		step(3);
		check(count == 1 && x(b) == 100, "and the world continues");
		start();
		first = body(new CircleShape(5), 0, 0);
		second = body(new CircleShape(5), 4, 0);
		second.mask = first.mask = 2;
		coin = trigger(new CircleShape(5), 2, 0);
		coin.group = 2;
		var collected = 0;
		first.onEnter = second.onEnter = other -> {
			collected++;
			other.enabled = false;
		};
		step(3);
		check(collected == 1, 'a collider a callback disables isn\'t touched by another body in the same step: $collected');
		start();
		b = body(new RectangleShape(10, 10), 0, 0);
		var plate = trigger(new CircleShape(5), 0, 0);
		plate.onEnter = _ -> SceneLayer2dTests.app.changeScene(new Scene2d());
		SceneLayer2dTests.frame(STEP);
		SceneLayer2dTests.frame(STEP);
		check(SceneLayer2dTests.app.scene != scene, "a callback may change the scene");
		SceneLayer2dTests.frame(STEP);
		check(Colliders2d.live.length == 0, "which releases its colliders");
	}

	// Groups and masks.
	static function groups():Void {
		for (solidMeets in [true, false])
			for (bodyMeets in [true, false]) {
				start();
				var wall = solid(new RectangleShape(10, 100), 50, 0);
				var b = body(new RectangleShape(10, 10), 0, 0);
				wall.group = 4;
				b.group = 2;
				wall.mask = solidMeets ? 2 : ~2;
				b.mask = bodyMeets ? 4 : ~4;
				var told = 0;
				b.onEnter = _ -> told++;
				b.velocity.x = 600;
				step(10);
				check((x(b) < 41) == (solidMeets && bodyMeets), "two colliders meet when each one's mask includes the other's group");
				check((told > 0) == (solidMeets && bodyMeets), "and touch alike");
			}
		start();
		tileWorld(["....", "####"]);
		var b = body(new RectangleShape(4, 4), 20, 0, 900);
		b.mask = ~1;
		step(60);
		check(y(b) > 100, "a body whose mask doesn't include group 1 passes through tiles");
	}

	// Shapes follow their nodes.
	static function shapes():Void {
		start();
		// Scaled by its parent across alone, and mirrored.
		for (scale in [2., -2.]) {
			var parent = scene.world.root.add(new Node2d());
			parent.transform.position.set(0, 0);
			parent.transform.scale.set(scale, 1);
			var wall = parent.add(new Collider2d(new RectangleShape(20, 100)));
			wall.transform.position.x = 50 * scale / 2;
			var b = body(new RectangleShape(10, 10), 0, 0);
			b.velocity.x = 600;
			step(60);
			checkNear(x(b), 75, "a scaled rectangle stops a body at its scaled side", .02);
			parent.dispose();
			b.dispose();
		}
		// A circle by the larger scale.
		var ball = solid(new CircleShape(10), 100, 0);
		ball.transform.scale.set(1, -3);
		var b = body(new RectangleShape(10, 10), 0, 0);
		b.velocity.x = 600;
		step(60);
		checkNear(x(b), 65, "a circle is scaled by the larger scale", .02);
		// A body's own scale, and its turn that doesn't apply.
		start();
		solid(new RectangleShape(400, 20), 0, 110);
		b = body(new RectangleShape(10, 20), 0, 0, 900);
		b.transform.scale.set(2, -2);
		b.transform.rotation = 1;
		step(60);
		checkNear(y(b), 80, "a body's shape is scaled and stays upright", .02);
		b.shape = new RectangleShape(10, 10);
		step(60);
		checkNear(y(b), 90, "a shape assigned is tested from the next step", .02);
		// A body under a turned, moved parent.
		start();
		solid(new RectangleShape(400, 20), 0, 110);
		var parent = scene.world.root.add(new Node2d());
		parent.transform.position.set(5, -7);
		parent.transform.rotation = 1;
		parent.transform.scale.set(2, 2);
		b = parent.add(new Body2d(new CircleShape(3)));
		b.gravity = 900;
		step(60);
		var place = b.computeWorldPosition();
		checkNear(place.x, 5, "a body falls down the layer under a turned node", .01);
		checkNear(place.y, 94, "to the floor", .02);
		// And under one scaled across alone.
		start();
		solid(new RectangleShape(400, 20), 0, 110);
		parent = scene.world.root.add(new Node2d());
		parent.transform.scale.set(2, 1);
		b = parent.add(new Body2d(new RectangleShape(5, 10)));
		b.velocity.x = 60;
		b.gravity = 900;
		step(60);
		place = b.computeWorldPosition();
		checkNear(place.x, 60, "a body under a scaled node moves in the layer's units", .01);
		checkNear(place.y, 95, "down too", .01);
		// A turned one, landed on its corner.
		start();
		solid(new RectangleShape(20, 20), 0, 60, Math.PI / 4);
		b = body(new CircleShape(5), 0, 0, 900);
		step(60);
		checkNear(y(b), 60 - 10 * Math.sqrt(2) - 5, "a circle rests on a turned box's corner", .05);
		// Sheared: by a turn under an uneven scale.
		start();
		parent = scene.world.root.add(new Node2d());
		parent.transform.scale.set(3, 1);
		var skewed = parent.add(new Collider2d(new RectangleShape(20, 20)));
		skewed.transform.position.y = 60;
		skewed.transform.rotation = Math.PI / 4;
		b = body(new RectangleShape(2, 2), 0, 0, 900);
		step(60);
		checkNear(y(b), 60 - 10 * Math.sqrt(2) - 1, "a body rests on a sheared box's corner", .05);
		// A very wide shape shrunk, and one grown wide.
		start();
		var wide = solid(new RectangleShape(20, 20), 0, 100),
			other = solid(new RectangleShape(10, 10), 3000, 100);
		check(scene.world.findColliders(3000, 100, 1).length == 1, "a small one is found where it is");
		wide.shape = new RectangleShape(10000, 20);
		step();
		check(scene.world.findColliders(3000, 100, 1).length == 2, "a shape grown very wide is found far from its middle");
		wide.shape = new RectangleShape(20, 20);
		step();
		check(scene.world.findColliders(3000, 100, 1).length == 1
			&& scene.world.findColliders(0, 100, 1)[0] == wide, "and small again, at it");
		wide.transform.position.x = 3000;
		step();
		check(scene.world.findColliders(3000, 100, 1).length == 2
			&& scene.world.findColliders(0, 100, 1).length == 0, "and where it is moved");
		other.dispose();
		check(scene.world.findColliders(3000, 100, 1).length == 1, "one disposed isn't found");
		// Not tested: without a size, or a place.
		start();
		for (shape in [
			new CircleShape(0),
			new CircleShape(-1),
			new CircleShape(Math.NaN),
			new RectangleShape(0, 10),
			new RectangleShape(10, -1),
			new RectangleShape(Math.NaN, 1),
			new RectangleShape(Math.POSITIVE_INFINITY, 1)
		])
			solid(shape, 50, 0);
		solid(new RectangleShape(10, 10), 50, 0).transform.scale.set(0, 1);
		solid(new RectangleShape(10, 10), Math.NaN, 0);
		b = body(new RectangleShape(10, 10), 0, 0);
		b.velocity.x = 600;
		step(10);
		check(x(b) == 100, "shapes without a size aren't tested");
		check(scene.world.findColliders(50, 0, 10).length == 0, "or found");
		b.velocity.set(Math.NaN, 5);
		step();
		check(x(b) == 100 && b.velocity.x == 0 && b.velocity.y == 0, "a velocity that isn't a number is set to 0");
		b.transform.position.x = Math.NaN;
		step(2);
		b.transform.position.set(0, 0);
		b.velocity.x = 60;
		step();
		checkNear(x(b), 1, "a body whose place wasn't a number continues once it is");
		var point = body(new CircleShape(0), 0, 0);
		point.velocity.x = 600;
		step(2);
		check(x(point) == 20, "a body without a size moves freely");
	}

	// A map of tiles 10 by 10 from rows of characters, its layer solid: '#' whole, and others as the tileset of TILE_SHAPES lists them.
	static function tileWorld(rows:Array<String>, ?fields:String, ?mapFields:String):TileLayer2d {
		var cells = [];
		for (row in rows)
			for (i in 0...row.length)
				cells.push("#LTRP".indexOf(row.charAt(i)) + 1);
		var shapes = rows.join("").indexOf("P") < 0 ? TILE_SHAPES : StringTools.replace(TILE_SHAPES, '"tiles": [', '"tiles": [$POLYGON,');
		return tileMap(TileMap2dTests.map(rows[0].length, rows.length, shapes,
			'[${TileMap2dTests.tiles("ground", rows[0].length, rows.length, cells, fields)}]', mapFields));
	}

	// The tiles: 1 whole; 2, its left 3 pixels; 3, its top 4; 4, two, one of them turned; 5, a polygon and an ellipse.
	static final TILE_SHAPES = '[{"firstgid": 1, "name": "shapes", "image": "shapes.png", "imagewidth": 50, "imageheight": 10, "tilewidth": 10,
		"tileheight": 10, "tilecount": 5, "columns": 5, "tiles": [
		{"id": 1, "objectgroup": {"type": "objectgroup", "objects": [{"id": 1, "x": 0, "y": 0, "width": 3, "height": 10}]}},
		{"id": 2, "objectgroup": {"type": "objectgroup", "objects": [{"id": 1, "x": 0, "y": 0, "width": 10, "height": 4}]}},
		{"id": 3, "objectgroup": {"type": "objectgroup", "objects": [{"id": 1, "x": 0, "y": 10, "width": 14.142135623730951, "height": 5, "rotation": -45},
			{"id": 2, "x": 0, "y": 0, "width": 0, "height": 5}]}}
		]}]';

	// Tiles solid in their whole cells.
	static final PLAIN_TILES = '[{"firstgid": 1, "name": "plain", "image": "shapes.png", "imagewidth": 50, "imageheight": 10, "tilewidth": 10,
		"tileheight": 10, "tilecount": 5, "columns": 5}]';

	// The fifth tile.
	static final POLYGON = '{"id": 4, "objectgroup": {"type": "objectgroup", "objects": [{"id": 1, "x": 0, "y": 0, "polygon": [{"x": 0, "y": 0}, {"x": 5, "y": 5}, {"x": 0, "y": 5}]},
			{"id": 2, "x": 0, "y": 0, "width": 4, "height": 4, "ellipse": true}]}}';

	static function tileMap(text:String):TileLayer2d {
		start();
		RendererTests.files.files.set("level.tmj", Bytes.ofString(text));
		RendererTests.files.files.set("shapes.png", Bytes.ofString("50x10 ffff0000"));
		var map = scene.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData("level.tmj")));
		for (_ in 0...8)
			SceneLayer2dTests.frame(0);
		var layer = map.findTileLayer("ground");
		layer.solid = true;
		return layer;
	}

	// A body dropped on tiles at an x: where it rests.
	static function drop(x:Float, size = 2.):Float {
		var b = body(new RectangleShape(size, size), x, -20, 900);
		step(120);
		var rest = y(b) + size / 2;
		var grounded = b.grounded;
		b.dispose();
		step();
		return grounded ? rest : Math.POSITIVE_INFINITY;
	}

	static function tiles():Void {
		var layer = tileWorld([".....", ".#...", "#####"]);
		checkNear(drop(5), 20, "a tile is solid in its cell", .01);
		checkNear(drop(15), 10, "each in its own", .01);
		check(drop(60) == Math.POSITIVE_INFINITY, "and only there");
		layer.setCell(3, 0, 1);
		checkNear(drop(35), 0, "a cell set is solid", .01);
		layer.setCell(3, 0, 0);
		checkNear(drop(35), 20, "and one emptied isn't", .01);
		layer.visible = false;
		checkNear(drop(5), 20, "a hidden layer's tiles stay solid", .01);
		layer.solid = false;
		check(drop(5) == Math.POSITIVE_INFINITY, "a layer that isn't solid doesn't stop a body");
		layer.solid = true;
		checkNear(drop(5), 20, "solid again", .01);
		// A run along it, and against the step in it.
		var b = body(new RectangleShape(8, 8), 48, 0, 900);
		step(60);
		for (_ in 0...60) {
			b.velocity.x = -100;
			step();
		}
		checkNear(x(b), 24, "a body runs along tiles to a wall of them", .01);
		check(b.blockedX == -1, "and is blocked");
		// Beside the map, the cells of the next row aren't its.
		tileWorld(["..", "##", "..", "##"]);
		check(drop(25) == Math.POSITIVE_INFINITY && drop(-5) == Math.POSITIVE_INFINITY, "a cell beside the map isn't solid");
		// The floor's seams.
		var long = "";
		for (_ in 0...200)
			long += "#";
		tileWorld([StringTools.replace(long, "#", "."), long]);
		for (speed in [20., 200, 900]) {
			b = body(new RectangleShape(8, 8), 100.5, 0, 900);
			step(30);
			for (k in 0...100) {
				b.velocity.x = k < 50 ? speed : -speed;
				step();
				check(b.grounded && b.blockedX == 0, 'tiles catch a body at ${x(b)}');
			}
		}
		// An exact corridor of tiles.
		tileWorld(["#####", ".....", "#####"]);
		b = body(new RectangleShape(10, 10), -20, 15);
		b.velocity.x = 300;
		step(20);
		checkNear(x(b), 80, "a body as large as a tile passes along a corridor of tiles", .01);

		// The rectangles of their collision shapes.
		layer = tileWorld([".....", "#LTRP", "....."]);
		checkNear(drop(11.5), 10, "a tile's rectangle is solid", .01);
		check(drop(15) == Math.POSITIVE_INFINITY, "and the rest of it isn't");
		checkNear(drop(25), 10, "another's", .01);
		checkNear(drop(44, 1), 10, "a tile with other shapes alone is solid in its cell", .01);
		// The turned one is a slope from the cell's bottom left to its top right: 14.1 long, 45 degrees up.
		checkNear(drop(35, .5), 15 - .25, "a turned rectangle is a slope", .05);
		var warnings = TileMap2dTests.warningsOf(() -> {
			var l = tileWorld(["#P"]);
			step(3);
			l.solid = false;
			step();
			l.solid = true;
			step();
		});
		check(warnings.filter(w -> w.indexOf("rectangles") >= 0).length == 1, 'a shape that isn\'t a rectangle is logged once: $warnings');
		// Flipped, as drawn: the left 3 pixels.
		var flips = [
			0 => [true, false, true, false],
			TiledMap.FLIPPED_HORIZONTALLY => [false, true, false, true],
			TiledMap.FLIPPED_VERTICALLY => [true, false, true, false],
			TiledMap.FLIPPED_DIAGONALLY => [true, true, false, false],
			TiledMap.FLIPPED_DIAGONALLY | TiledMap.FLIPPED_VERTICALLY => [false, false, true, true],
			TiledMap.FLIPPED_DIAGONALLY | TiledMap.FLIPPED_HORIZONTALLY => [true, true, false, false]
		];
		for (flip => corners in flips) {
			layer = tileWorld(["."]);
			layer.setCell(0, 0, 2 | flip);
			for (k in 0...4) {
				// A ray down onto each corner's square of 2 from above it, or a little.
				var cx = k % 2 == 0 ? 1 : 9, cy = k < 2 ? 1 : 9;
				var hit = scene.world.castRay(cx, cy - 3, cx, cy + .5);
				check((hit != null) == corners[k]
					|| (hit == null && corners[k] && k >= 2 && scene.world.castRay(cx + (k % 2 == 0 ? 12 : -12), cy, cx, cy) != null)
					|| (hit == null && corners[k] && scene.world.castRay(cx, cy + 12, cx, cy) != null),
					'a flipped tile\'s rectangle, $flip at $cx, $cy');
			}
		}
		// Tiles larger than their cells and moved by their tileset's offset, their rectangles with them, however far from their cell;
		// and tiles drawn at their cells' size, their rectangles scaled.
		var tall = (fields:String) -> '[{"firstgid": 1, "name": "tall", "image": "shapes.png", "imagewidth": 50, "imageheight": 40, "tilewidth": 10,
			"tileheight": 40, "tilecount": 5, "columns": 5, $fields, "tiles": [{"id": 0, "objectgroup": {"type": "objectgroup", "objects": [
			{"id": 1, "x": 0, "y": 4, "width": 5, "height": 16}]}}]}]';
		for (offset in [[0, 0], [12, 0], [-25, 0], [0, -33], [0, 41]]) {
			var empty = [for (_ in 0...100) 0];
			empty[5 * 10 + 5] = 1;
			layer = tileMap(TileMap2dTests.map(10, 10, tall('"tileoffset": {"x": ${offset[0]}, "y": ${offset[1]}}'),
				'[${TileMap2dTests.tiles("ground", 10, 10, empty)}]'));
			var hit = scene.world.castRay(50 + offset[0] + 2, -100, 50 + offset[0] + 2, 23 + offset[1] + 2);
			check(hit != null && near(hit.y, 24 + offset[1]) && hit.column == 5 && hit.row == 5, 'a tall tile\'s rectangle, offset by $offset');
			hit = scene.world.castRay(-100, 30 + offset[1], 53 + offset[0], 30 + offset[1]);
			check(hit != null && near(hit.x, 50 + offset[0]), 'from its side, offset by $offset');
			check(scene.world.castRay(50 + offset[0] + 7, -100, 50 + offset[0] + 7, 300) == null, 'and not beside it, $offset');
			var b = body(new RectangleShape(2, 2), 50 + offset[0] + 2, 10 + offset[1], 900);
			step(30);
			checkNear(y(b), 23 + offset[1], 'a body rests on it, $offset', .01);
		}
		// Flipped across its diagonal, its sides exchanged.
		var one = [for (_ in 0...100) 0];
		one[5 * 10 + 5] = 1 | TiledMap.FLIPPED_DIAGONALLY;
		layer = tileMap(TileMap2dTests.map(10, 10, tall('"spacing": 0'), '[${TileMap2dTests.tiles("ground", 10, 10, one)}]'));
		var flat = scene.world.castRay(60, 0, 60, 100);
		check(flat != null && near(flat.y, 50), "a tall tile flipped across its diagonal is wide");
		flat = scene.world.castRay(0, 52, 100, 52);
		check(flat != null && near(flat.x, 54) && scene.world.castRay(0, 57, 100, 57) == null, "its rectangle with it");
		layer = tileMap(TileMap2dTests.map(1, 1, tall('"tilerendersize": "grid"'), '[${TileMap2dTests.tiles("ground", 1, 1, [1])}]'));
		checkNear(drop(2, 1), 1, "a tile drawn at its cell's size has its rectangle scaled", .01);
		check(drop(7, 1) == Math.POSITIVE_INFINITY, "across too");
		// The layer's offset, and its node's scale and turn.
		layer = tileWorld(["#"], '"offsetx": 100, "offsety": 50');
		checkNear(drop(105), 50, "a layer's offset moves its tiles", .01);
		layer = tileWorld(["###"], '"parallaxx": 0.5');
		checkNear(drop(5), 0, "a layer's parallax doesn't", .01);
		layer = tileWorld(["###"]);
		layer.map.transform.scale.set(2, 3);
		layer.map.transform.position.y = 4;
		checkNear(drop(55), 4, "a scaled map's tiles are scaled", .01);
		check(drop(63) == Math.POSITIVE_INFINITY, "and only there");
		layer = tileWorld(["#####", "#####"]);
		layer.map.transform.rotation = .3;
		b = body(new RectangleShape(4, 4), 20, -20, 900);
		step(60);
		check(b.grounded, "a turned map's tiles are a slope");
		for (_ in 0...30) {
			b.velocity.x = 20;
			step();
			check(b.grounded && b.blockedX == 0, "walked on without catching");
		}
		layer = tileWorld(["#####"]);
		layer.map.transform.scale.set(-1, 1);
		checkNear(drop(-25), 0, "a mirrored map's tiles are mirrored", .01);
		// An infinite map, its cells before 0.
		layer = tileMap('{"type": "map", "orientation": "orthogonal", "infinite": true, "width": 4, "height": 4, "tilewidth": 10, "tileheight": 10,
			"tilesets": $TILE_SHAPES, "layers": [{"type": "tilelayer", "name": "ground", "width": 2, "height": 1, "startx": -32, "starty": -16,
			"chunks": [{"x": -32, "y": -16, "width": 2, "height": 1, "data": [1, 1]}]}]}');
		b = body(new RectangleShape(4, 4), -315, -200, 900);
		step(60);
		checkNear(y(b), -162, "an infinite map's tiles are solid where they are", .01);
		// An isometric map's aren't.
		layer = tileWorld(["###"]);
		layer.map.parts.drawn = false;
		check(drop(5) == Math.POSITIVE_INFINITY, "a map whose tiles aren't drawn isn't solid");
		// Loaded again, the layer stays solid.
		layer = tileWorld(["###"]);
		step();
		var map = layer.map;
		map.build();
		var again = map.findTileLayer("ground");
		check(again != layer && !again.solid, "the layers are others");
		step();
		check(again.solid, "a map loaded again has the same layers solid");
		checkNear(drop(5), 0, "and stops a body", .01);
		map.dispose();
		step();
		check(drop(5) == Math.POSITIVE_INFINITY, "a map disposed doesn't");
	}

	// A solid tile layer that the application moves moves the bodies standing on it and pushes those it moves into.
	static function movingTiles():Void {
		for (kind in ["layer", "map", "parent"]) {
			var layer = tileWorld(["##########"]);
			var mover:Node2d = kind == "layer" ? layer : layer.map;
			if (kind == "parent") {
				mover = scene.world.root.add(new Node2d());
				mover.add(layer.map);
			}
			var b = body(new RectangleShape(4, 4), 25, -20, 900);
			step(60);
			check(b.grounded && b.floor == null && b.floorTiles == layer, 'a body landed on tiles, moved by the $kind');
			for (by in [
				[2., 0.],
				[-3., 0.],
				[0., -4.],
				[0., 4.],
				[5., -7.],
				[-30., 20.],
				[0., 25.],
				[0., -25.]
			])
				for (_ in 0...10) {
					mover.transform.position.x += by[0];
					mover.transform.position.y += by[1];
					step();
					check(b.grounded && b.floorTiles == layer, 'a moved tile layer moves a body on it by $by, the $kind');
					checkNear(x(b), 25 + mover.transform.position.x, 'across with it, by $by, the $kind', .01);
					checkNear(y(b), -2 + mover.transform.position.y, 'on it, by $by, the $kind', .02);
				}
			// Turned and scaled, the body stays on it.
			for (_ in 0...30) {
				mover.transform.rotation += .01;
				step();
				check(b.grounded, 'a turning tile layer has a body stay on it, the $kind');
			}
			var cos = Math.cos(.3), sin = Math.sin(.3);
			for (k in 1...11) {
				mover.transform.scale.set(1 + k * .05, 1 + k * .05);
				step();
				var scale = 1 + k * .05;
				var dx = x(b) - mover.transform.position.x,
					dy = y(b) - mover.transform.position.y;
				check(b.grounded, 'a growing tile layer has a body stay on it, the $kind');
				// The place under the body's middle, 2 below it, moves with the layer.
				checkNear((dx * cos + (dy + 2) * sin) / scale, 25, 'along it as it grows, the $kind', .1);
			}
		}
		// Stopped, it doesn't move the body.
		var layer = tileWorld(["##########"]);
		var b = body(new RectangleShape(4, 4), 25, -20, 900);
		step(60);
		for (_ in 0...5) {
			layer.transform.position.x += 3;
			layer.transform.position.y -= 2;
			step();
		}
		var restX = x(b), restY = y(b);
		step(5);
		check(x(b) == restX && y(b) == restY && b.grounded, "a tile layer that stopped doesn't move a body on it");
		// Turning, it pushes a body beside it that it turns into.
		layer = tileWorld(["##########"]);
		b = body(new RectangleShape(4, 4), 90, 14);
		for (_ in 0...10) {
			layer.transform.rotation += .02;
			step();
		}
		var along = x(b) * Math.cos(.2) + y(b) * Math.sin(.2),
			across = -x(b) * Math.sin(.2) + y(b) * Math.cos(.2);
		check(across > 10 + 1.9 && along > 80, 'a turning tile layer pushes a body it turns into: $along, $across');
		// Moved far in one step, it pushes a body on its way, and not one beyond it: its tiles of a tileset without collision shapes, which
		// don't reach out of their cells.
		layer = tileMap(TileMap2dTests.map(1, 3, PLAIN_TILES, '[${TileMap2dTests.tiles("ground", 1, 3, [1, 1, 1])}]'));
		b = body(new RectangleShape(10, 10), 200, 15);
		var beyond = body(new RectangleShape(10, 10), 600, 15);
		step();
		layer.transform.position.x = 400;
		step();
		checkNear(x(b), 415, "a tile layer moved far pushes a body on its way", .02);
		check(x(beyond) == 600, "and not one beyond it");
		layer = tileMap(TileMap2dTests.map(3, 1, PLAIN_TILES, '[${TileMap2dTests.tiles("ground", 3, 1, [1, 1, 1])}]'));
		b = body(new RectangleShape(10, 10), 15, -200);
		step();
		layer.transform.position.y = -400;
		step();
		checkNear(y(b), -405, "and up", .02);
		checkNear(x(b), 15, "straight up", .02);
		// Loaded again elsewhere than the layer was, or moved to another layer, it doesn't push the bodies between.
		layer = tileWorld(["##########"]);
		layer.transform.position.x = -200;
		b = body(new RectangleShape(10, 10), -50, 5);
		step();
		layer.map.build();
		step();
		check(x(b) == -50, 'a layer loaded again at another place doesn\'t push: ${x(b)}');
		layer = tileWorld(["##########"]);
		layer.map.transform.position.x = -200;
		var other = scene.addSceneLayer(new helix.gyre.SceneLayer2d());
		b = other.root.add(new Body2d(new RectangleShape(10, 10)));
		b.transform.position.set(-50, 5);
		step();
		other.root.add(layer.map);
		layer.map.transform.position.x = 0;
		step();
		check(x(b) == -50, 'a map moved to another layer doesn\'t push its bodies: ${x(b)}');
		scene.removeSceneLayer(other);
		// At most to a wall.
		layer = tileWorld(["##########"]);
		b = body(new RectangleShape(4, 4), 25, -20, 900);
		step(60);
		solid(new RectangleShape(10, 200), 60, 0);
		for (_ in 0...12) {
			layer.transform.position.x += 3;
			step();
		}
		checkNear(x(b), 53, "a body on a moving tile layer is stopped by a wall", .01);
		check(b.grounded, "and stays on the layer");
		// Pushed across by a wall of tiles, at any speed, and not pulled back.
		for (speed in [1., 5, 30, 300]) {
			layer = tileWorld(["#", "#", "#"]);
			b = body(new RectangleShape(10, 10), 15, 15);
			step();
			for (k in 1...5) {
				layer.transform.position.x += speed;
				step();
				checkNear(x(b), 15 + speed * k, 'a tile layer pushes a body by $speed', .02);
				checkNear(y(b), 15, "straight");
			}
			layer.transform.position.x -= speed;
			step();
			checkNear(x(b), 15 + speed * 4, "and doesn't pull it", .02);
		}
		// Placed elsewhere while it isn't solid, it doesn't push.
		layer = tileWorld(["#", "#", "#"]);
		b = body(new RectangleShape(10, 10), 15, 15);
		step();
		layer.solid = false;
		step();
		layer.transform.position.x = 100;
		layer.solid = true;
		step();
		check(x(b) == 15 && y(b) == 15, "a tile layer placed elsewhere while it isn't solid doesn't push");
		layer.transform.position.x = -100;
		step();
		checkNear(x(b), -105, "moved back past the body, it pushes the body", .02);
		checkNear(y(b), 15, "across");
		// Rising, it lifts a body that wasn't on it; and the map's move pushes alike.
		for (kind in ["layer", "map"]) {
			layer = tileWorld(["#####"]);
			var mover:Node2d = kind == "layer" ? layer : layer.map;
			b = body(new RectangleShape(10, 10), 25, -60);
			for (_ in 0...10) {
				mover.transform.position.y -= 20;
				step();
			}
			checkNear(y(b), mover.transform.position.y - 5, 'a rising tile layer lifts a body, the $kind', .02);
			checkNear(x(b), 25, 'straight up, the $kind', .02);
		}
		// A tile emptied under a body ends its ride.
		layer = tileWorld(["##########"]);
		b = body(new RectangleShape(4, 4), 25, -20, 900);
		step(60);
		layer.transform.position.x += 2;
		step();
		checkNear(x(b), 27, "a body rides the layer", .01);
		layer.setCell(2, 0, 0);
		layer.transform.position.x += 2;
		step();
		checkNear(x(b), 27, "a tile emptied under a body ends its ride", 1e-9);
		step(30);
		check(y(b) > 10 && !b.grounded, 'and the body falls through: ${y(b)}');
		// Loaded again, a map's layer is another node at the map's place: the bodies on the old one aren't moved by it.
		layer = tileWorld(["##########"]);
		b = body(new RectangleShape(4, 4), 25, -20, 900);
		step(60);
		for (_ in 0...10) {
			layer.transform.position.x += 3;
			step();
		}
		checkNear(x(b), 55, "a body rides a layer", .01);
		var restX = x(b), restY = y(b);
		var map = layer.map;
		map.build();
		var again = map.findTileLayer("ground");
		check(again != layer && again.transform.position.x == 0, "loaded again, the layer is another, at the map's place");
		step();
		check(x(b) == restX && y(b) == restY && b.grounded && b.floorTiles == again, 'a map loaded again doesn\'t move a body that rode it: ${x(b)}, ${y(b)}');
		for (_ in 0...5) {
			again.transform.position.x += 3;
			step();
		}
		checkNear(x(b), 70, "and the new layer moves it", .01);
		// While a map loads again, its tiles aren't solid; once loaded, they are.
		layer = tileWorld(["##########"]);
		RendererTests.files.files.set("level2.tmj", RendererTests.files.files.get("level.tmj"));
		b = body(new RectangleShape(4, 4), 25, -20, 900);
		step(60);
		map = layer.map;
		map.transform.position.x = 10;
		step();
		restX = x(b);
		map.dataHandle = SceneLayer2dTests.app.resources.loadTileMapData("level2.tmj");
		check(map.sync() == null, "the map's data loads");
		step();
		check(x(b) == restX && !b.grounded, 'a step while the map loads: the body falls, and isn\'t moved across: ${x(b)}');
		for (_ in 0...8)
			SceneLayer2dTests.frame(0);
		again = map.findTileLayer("ground");
		check(again != null && again != layer, "the map has loaded");
		step();
		check(again.solid, "and its layer is solid");
		step(10);
		check(b.grounded && near(y(b), -2, .01) && x(b) == restX, 'and stops the body: ${x(b)}, ${y(b)}');
		// Out of a whole tile through its face beside a tile of rectangles, and out of those.
		layer = tileWorld(["#L.."]);
		b = body(new RectangleShape(2, 2), 8.5, 5);
		step();
		check(x(b) > 13.9 || y(b) < -.9, 'a body is moved out of a whole tile beside a tile of rectangles, and out of them: ${x(b)}, ${y(b)}');
	}

	static function queries():Void {
		start();
		var world = scene.world;
		check(world.findColliders(0, 0, 100).length == 0 && world.castRay(0, 0, 100, 0) == null, "an empty layer");
		var wall = solid(new RectangleShape(10, 100), 50, 0);
		var coin = trigger(new CircleShape(5), 20, 0);
		var b = body(new CircleShape(4), 80, 0);
		b.group = 2;
		// Before any step, and a collider placed since the last query is found once another is created.
		var found = world.findColliders(50, 0, 200);
		check(found.length == 3 && found.indexOf(wall) >= 0 && found.indexOf(coin) >= 0 && found.indexOf(b) >= 0, "every collider in a circle is found");
		check(world.findColliders(24, 0, 0).length == 1 && world.findColliders(26, 0, 0).length == 0, "at a point");
		check(world.findColliders(26, 0, 2)[0] == coin, "by its shape");
		check(world.findColliders(58, 52, 4.2).length == 1 && world.findColliders(58, 53, 4.2).length == 0, "at a corner by the distance");
		found = world.findColliders(50, 0, 200, 2, found);
		check(found.length == 1 && found[0] == b, "by its groups, into the array provided");
		check(world.findColliders(0, 0, Math.NaN).length == 0
			&& world.findColliders(0, 0, -1).length == 0, "a radius below 0 doesn't reach any");
		var hit = world.castRay(0, 0, 100, 0);
		check(hit.collider == wall && hit.tileLayer == null && hit.x == 45 && hit.y == 0 && hit.normalX == -1 && hit.normalY == 0 && hit.distance == 45,
			"a ray meets the first solid and passes through a trigger");
		check(world.castRay(0, 0, 44, 0) == null, "at most to its end");
		check(world.castRay(0, 0, 0, 0) == null
			&& world.castRay(0, 0, Math.NaN, 0) == null
			&& world.castRay(0, 0, Math.POSITIVE_INFINITY, 0) == null,
			"a ray without a length doesn't meet any");
		var out = new ColliderHit2d();
		hit = world.castRay(100, 0, 0, 0, out);
		check(hit == out && hit.collider == b && near(hit.x, 84) && hit.normalX == 1, "a ray meets a body");
		check(world.castRay(80, 0, 0, 0, 2, out) == null
			&& out.collider == b, "not from inside it, and the out is unchanged without a hit");
		check(world.castRay(100, 0, 0, 0, 1).collider == wall, "by its groups");
		b.isTrigger = true;
		check(world.castRay(100, 0, 0, 0).collider == wall, "a body that isn't solid is passed through");
		wall.enabled = false;
		check(world.castRay(0, 0, 100, 0) == null && world.findColliders(50, 0, 1).length == 0, "what is disabled isn't met or found");
		wall.enabled = true;
		step();
		wall.dispose();
		check(world.castRay(0, 0, 100, 0) == null && world.findColliders(50, 0, 1).length == 0, "or what was disposed since");
		// A turned one, and a one-way one.
		var slope = solid(new RectangleShape(100, 10), 0, 50, Math.PI / 4);
		hit = world.castRay(0, 0, 0, 100);
		checkNear(hit.y, 50 - 5 * Math.sqrt(2), "a ray meets a turned rectangle");
		checkNear(hit.normalX, Math.sqrt(.5), "its normal turned");
		checkNear(hit.normalY, -Math.sqrt(.5), "out of it");
		slope.transform.rotation = 0;
		slope.oneWay = true;
		step();
		check(world.castRay(0, 0, 0, 100).collider == slope
			&& world.castRay(0, 100, 0, 0) == null, "a one-way collider is met from above alone");
		// The places are read before the first query of a step or an update.
		scene.onUpdate = _ -> {
			slope.transform.position.y = 70;
			hit = world.castRay(0, 0, 0, 100);
		};
		SceneLayer2dTests.frame(STEP);
		check(hit.y == 65, "a collider moved is met at its new place");
		scene.onUpdate = null;
		slope.transform.position.y = 20;
		new Collider2d(new CircleShape(1));
		check(world.castRay(0, 0, 0, 100).y == 15, "and after another is created");
		// Tiles.
		var layer = tileWorld(["....", "..##"]);
		world = scene.world;
		hit = world.castRay(5, 15, 100, 15);
		check(hit.collider == null && hit.tileLayer == layer && hit.column == 2 && hit.row == 1 && hit.x == 20 && hit.normalX == -1 && hit.distance == 15,
			"a ray meets a tile");
		check(world.castRay(5, 15, 100, 15, 2) == null, "which is of group 1");
		hit = world.castRay(-1e7, -1e7 - 5, 1e7, 1e7 - 5);
		check(hit != null && hit.column == 2 && hit.row == 1, "a very long ray meets a tile");
		hit = world.castRay(25, 15, 100, 15);
		check(hit.column == 3 && hit.distance == 5, "a ray that starts inside a tile meets the next");
		solid(new RectangleShape(2, 10), 15, 15);
		check(world.castRay(5, 15, 100, 15).collider != null, "what is first is met, a tile or a collider");
		hit = world.castRay(100, 15, 5, 15, hit);
		check(hit.collider == null && hit.column == 3, "a hit written again doesn't retain the collider");
		// A layer that isn't in a scene.
		var apart = new SceneLayer2d();
		var c = apart.root.add(new Collider2d(new CircleShape(5)));
		check(apart.findColliders(0, 0, 1)[0] == c, "a layer outside a scene is searched too");
		c.dispose();
	}

	static function frames():Void {
		start();
		var b = body(new RectangleShape(10, 10), 0, 0);
		var order = "";
		scene.onStep = _ -> {
			order += 'step${Math.round(x(b))} ';
			b.velocity.x = 600;
		};
		SceneLayer2dTests.frame(STEP * 2);
		check(order == "step0 step10 " && x(b) == 20, 'a body moves after each fixedUpdate: $order');
		SceneLayer2dTests.frame(STEP / 2);
		checkNear(b.computeDrawnPosition().x, 15, "and is drawn between its last two steps");
		check(b.computeWorldPosition().x == 20, "its place where it is");
		SceneLayer2dTests.frame(STEP);
		SceneLayer2dTests.frame(0);
		checkNear(b.computeDrawnPosition().x, 25, "and between the next two");
		scene.paused = true;
		scene.onStep = null;
		var still = x(b);
		for (_ in 0...10)
			SceneLayer2dTests.frame(STEP);
		check(x(b) == still, "a paused scene's bodies stop");
		b.processMode = Always;
		SceneLayer2dTests.frame(STEP * 2);
		checkNear(x(b), still + 20, "but for those that run Always");
		check(b.computeDrawnPosition().x == x(b), "drawn where they are");
		var plate = trigger(new RectangleShape(10, 10), x(b) + 100, 0);
		var pausable = body(new RectangleShape(10, 10), x(b) + 100, 0);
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
		scene.paused = true;
		for (_ in 0...5)
			SceneLayer2dTests.frame(STEP);
		check(logged() == "", "a pause doesn't end touches");
		scene.paused = false;
		// A layer removed isn't stepped, and one added is.
		SceneLayer2dTests.frame(STEP);
		var second = scene.addSceneLayer(new SceneLayer2d());
		var other = second.root.add(new Body2d(new CircleShape(5)));
		other.velocity.x = 60;
		var wall = scene.world.root.add(new Collider2d(new RectangleShape(2, 100)));
		wall.transform.position.x = 20;
		for (_ in 0...60)
			SceneLayer2dTests.frame(STEP);
		checkNear(x(other), 60, "each layer's colliders are its own", 1);
		scene.removeSceneLayer(second);
		var at = x(other);
		for (_ in 0...5)
			SceneLayer2dTests.frame(STEP);
		check(x(other) == at, "a layer outside the scene isn't stepped");
		scene.addSceneLayer(second);
		// Moved to the other layer, it meets what's there.
		other.transform.position.x = 0;
		scene.world.root.add(other);
		for (_ in 0...60)
			SceneLayer2dTests.frame(STEP);
		checkNear(x(other), 14, "a body moved to another layer meets its colliders", .01);
		// Steps that aren't a body's world: an application paused while hidden, and quit in a step.
		scene.onStep = _ -> SceneLayer2dTests.app.quit();
		SceneLayer2dTests.frame(STEP);
		check(SceneLayer2dTests.app.scene == scene, "and the application quits in a step");
		// The children of a body follow it, and a class that extends one.
		start();
		var player = scene.world.root.add(new Player());
		SceneLayer2dTests.frame(STEP);
		check(player.sprite.computeWorldPosition().x == 1, "a body's children move with it");
	}

	static function crowd():Void {
		// Two bodies in one place spread.
		start();
		var a = body(new CircleShape(5), 0, 0),
			b = body(new CircleShape(5), 0, 0);
		a.pushable = b.pushable = true;
		step(30);
		var apart = Math.sqrt(Math.pow(x(a) - x(b), 2) + Math.pow(y(a) - y(b), 2));
		checkNear(apart, 10, "two bodies in one place are pushed apart", .05);
		checkNear(x(a) + x(b), 0, "each by half");
		// One that isn't pushable pushes the other.
		start();
		a = body(new RectangleShape(10, 10), 0, 0);
		b = body(new RectangleShape(10, 10), 4, 1);
		b.pushable = true;
		step(3);
		check(x(a) == 0 && y(a) == 0, "a body that isn't pushable isn't moved");
		checkNear(x(b), 10, "and pushes one that is out of it", .05);
		// Not through a wall, not by one it doesn't meet.
		start();
		a = body(new RectangleShape(10, 10), 0, 0);
		b = body(new RectangleShape(10, 10), 4, 0);
		b.pushable = true;
		solid(new RectangleShape(10, 100), 15, 0);
		step(10);
		check(x(b) < 5.01, "a push stops at a wall");
		var pushedTo = x(b);
		b.mask = ~1;
		step(10);
		check(x(b) == pushedTo, "and a body of a group it doesn't meet doesn't push");
		// With gravity, across alone, and on the ground.
		start();
		solid(new RectangleShape(1000, 20), 0, 110);
		solid(new RectangleShape(1000, 20), 300, 110, -.4);
		var group = [for (i in 0...20) body(new CircleShape(5), i * 2 + 60, 80, 900)];
		for (g in group)
			g.pushable = true;
		step(60);
		for (k in 0...60) {
			step();
			for (g in group)
				check(g.grounded, 'a pushed body stays on the ground: $k at ${x(g)}, ${y(g)}');
		}
		// Many that spread and come to rest.
		for (begun in ["one place", "a square", "a chase"]) {
			start();
			var bodies = [
				for (i in 0...CROWD)
					body(new CircleShape(5), begun == "a square" ? i % 14 * 3 : 0, begun == "a square" ? Std.int(i / 14) * 3 : 0)
			];
			for (b in bodies)
				b.pushable = true;
			for (k in 0...(begun == "a chase" ? 600 : 1000)) {
				if (begun == "a chase")
					for (b in bodies) {
						var length = Math.sqrt(x(b) * x(b) + y(b) * y(b));
						b.velocity.set(length > 2 ? -x(b) / length * 30 : 0, length > 2 ? -y(b) / length * 30 : 0);
					}
				step();
			}
			var most = 0., deepest = 0.;
			var before = [for (b in bodies) [x(b), y(b)]];
			if (begun != "a chase") {
				step();
				for (i in 0...CROWD)
					most = Math.max(most, Math.sqrt(Math.pow(x(bodies[i]) - before[i][0], 2) + Math.pow(y(bodies[i]) - before[i][1], 2)));
			} else {
				// Pressed on, each shakes less than a pixel.
				for (_ in 0...30) {
					step();
					for (b in bodies) {
						var length = Math.sqrt(x(b) * x(b) + y(b) * y(b));
						b.velocity.set(length > 2 ? -x(b) / length * 30 : 0, length > 2 ? -y(b) / length * 30 : 0);
					}
					for (i in 0...CROWD) {
						most = Math.max(most, Math.sqrt(Math.pow(x(bodies[i]) - before[i][0], 2) + Math.pow(y(bodies[i]) - before[i][1], 2)));
					}
				}
			}
			for (i in 0...CROWD)
				for (k in 0...i)
					deepest = Math.max(deepest, 10 - Math.sqrt(Math.pow(x(bodies[i]) - x(bodies[k]), 2) + Math.pow(y(bodies[i]) - y(bodies[k]), 2)));
			if (begun == "a chase") {
				check(most < 1.5, 'a crowd pressed on is calm: $most');
				check(deepest < 4, 'and spread: $deepest');
			} else {
				check(most < .001, 'a crowd from $begun rests: $most');
				check(deepest < .05, 'and is spread: $deepest');
			}
		}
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
		seams();
		gaps();
		speeds();
		inside();
		moving();
		oneWays();
		touches();
		groups();
		shapes();
		tiles();
		movingTiles();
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

/** A body that an application extends, with its sprite. */
private class Player extends Body2d {
	/** The sprite under it. */
	public final sprite:Sprite2d;

	/** Creates the player, moving right. */
	public function new() {
		super(new RectangleShape(10, 10));
		sprite = add(new Sprite2d());
		velocity.x = 60;
	}
}
