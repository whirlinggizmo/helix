import helix.gyre.Body2d;
import helix.gyre.Collider2d;
import helix.gyre.ColliderShape2d;
import helix.gyre.TileLayer2d;
import helix.gyre.collision.Colliders2d;
import helix.math.Random;
import helix.math.Vector2;
import SceneLayer2dTests.Scene2d;
import helix.gyre.RectangleShape;
import helix.gyre.CircleShape;

/** Checks Gyre's 2D arcade collision over worlds at random, each a closed arena of thin walls with rectangles and circles turned,
	scaled, mirrored and overlapping, some of them moving or one-way, and solid tiles, some of them moving, in which boxes and circles of
	many sizes move at many speeds, with and without gravity and with a steepest ground at random, some a crowd. After each step a body isn't inside a still solid, by a test of its own, hasn't
	passed out of the arena, and hasn't gained speed. The places and velocities of every body are the same to the bit on every target:
	their hash is recorded. */
@:access(helix.gyre)
@:access(helix.gyre.collision)
@:access(Collision2dTests)
class CollisionWorlds2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// How far inside a solid a body may be: a body's skin, and the ground's slack.
	static inline final INSIDE = .04;

	// Half the arena's side.
	static inline final ARENA = 200;

	// The hash of every world. Recorded; another is printed as it is found.
	static inline final RECORDED = -1958601033;

	static var hash = 0x811c9dc5;

	static function add(value:Float):Void {
		var bits = haxe.io.FPHelper.doubleToI64(value);
		for (half in [bits.low, bits.high]) {
			hash ^= half;
			hash = hash * 31 | 0;
			hash ^= hash >>> 15;
		}
	}

	static var random:Random;

	static function between(low:Float, high:Float):Float
		return low + random.nextFloat() * (high - low);

	// A still solid's corners in order, or a circle's middle and radius.
	static function corners(collider:Collider2d):Array<Vector2> {
		var rectangle = Std.downcast(collider.shape, RectangleShape);
		var shape = if (rectangle != null) {
			var width = rectangle.width, height = rectangle.height;
			[[-width, -height], [width, -height], [width, height], [-width, height]];
		} else [[0., 0]];
		var world = collider.computeWorld();
		return [for (p in shape) world.transformPoint(p[0] / 2, p[1] / 2)];
	}

	// How deep a body is inside a shape of corners, or of one corner and a radius, the body a box of half hx, hy or a circle of radius r.
	static function depth(x:Float, y:Float, hx:Float, hy:Float, r:Float, points:Array<Vector2>, radius:Float):Float {
		if (points.length == 1 && r > 0)
			return r + radius - Math.sqrt(Math.pow(x - points[0].x, 2) + Math.pow(y - points[0].y, 2));
		if (points.length == 1) {
			var dx = Math.abs(x - points[0].x) - hx,
				dy = Math.abs(y - points[0].y) - hy;
			if (dx <= 0 && dy <= 0)
				return radius - Math.max(dx, dy);
			return radius - Math.sqrt(Math.pow(Math.max(dx, 0), 2) + Math.pow(Math.max(dy, 0), 2));
		}
		// The least overlap along each axis that may part them.
		var axes = [new Vector2(1, 0), new Vector2(0, 1)];
		var middle = new Vector2();
		for (i in 0...4) {
			var p = points[i], q = points[(i + 1) % 4];
			axes.push(new Vector2(q.y - p.y, p.x - q.x).normalize());
			middle.add(p.scale(.25), middle);
			if (r > 0)
				axes.push(new Vector2(x - p.x, y - p.y).normalize());
		}
		if (r > 0) {
			axes.shift();
			axes.shift();
		}
		var least = Math.POSITIVE_INFINITY;
		for (axis in axes) {
			if (axis.length == 0)
				continue;
			var low = Math.POSITIVE_INFINITY, high = Math.NEGATIVE_INFINITY;
			for (p in points) {
				var at = p.dot(axis);
				low = Math.min(low, at);
				high = Math.max(high, at);
			}
			var at = x * axis.x + y * axis.y,
				reach = r > 0 ? r : hx * Math.abs(axis.x) + hy * Math.abs(axis.y);
			least = Math.min(least, Math.min(high - at + reach, at + reach - low));
		}
		return least;
	}

	static function radiusOf(collider:Collider2d):Float {
		if (!Std.isOfType(collider.shape, CircleShape))
			return 0;
		var radius = (cast collider.shape : CircleShape).radius;
		var world = collider.computeWorld();
		return radius * Math.sqrt(Math.max(world.a * world.a + world.b * world.b, world.c * world.c + world.d * world.d));
	}

	static var still:Array<Collider2d>;
	static var stillCorners:Array<Array<Vector2>>;
	static var tileCorners:Array<Array<Vector2>>;

	// The deepest a body is inside what is still.
	static function inside(body:Body2d):Float {
		var hx = 0., hy = 0., r = 0.;
		if (Std.isOfType(body.shape, CircleShape))
			r = (cast body.shape : CircleShape).radius;
		else {
			var rectangle:RectangleShape = cast body.shape;
			hx = rectangle.width / 2;
			hy = rectangle.height / 2;
		}
		var p = body.transform.position, deepest = 0.;
		for (i in 0...still.length)
			deepest = Math.max(deepest, depth(p.x, p.y, hx, hy, r, stillCorners[i], radiusOf(still[i])));
		for (points in tileCorners)
			if (Math.abs(points[0].x - p.x) < 60 && Math.abs(points[0].y - p.y) < 60)
				deepest = Math.max(deepest, depth(p.x, p.y, hx, hy, r, points, 0));
		return deepest;
	}

	// The places tested along a ray.
	static inline final SAMPLES = #if long 200 #else 20 #end;

	// Rays and circles at random, against the still solids and tiles by a test of its own.
	static function look(scene:Scene2d):Void {
		var all = stillCorners.concat(tileCorners);
		var radii = [for (collider in still) radiusOf(collider)].concat([for (_ in tileCorners) 0.]);
		for (_ in 0...30) {
			var fromX = between(-ARENA, ARENA), fromY = between(-ARENA, ARENA);
			var toX = between(-ARENA, ARENA), toY = between(-ARENA, ARENA);
			var inside = (x:Float, y:Float) -> {
				var deepest = Math.NEGATIVE_INFINITY;
				for (i in 0...all.length)
					deepest = Math.max(deepest, depth(x, y, 0, 0, 1e-9, all[i], radii[i]));
				return deepest;
			}
			if (inside(fromX, fromY) > -.1)
				continue;
			// The still colliders alone are of group 2, and the tiles of 1.
			var hit = scene.world.castRay(fromX, fromY, toX, toY, 3);
			if (hit != null && hit.collider != null && still.indexOf(hit.collider) < 0)
				continue;
			var length = Math.sqrt(Math.pow(toX - fromX, 2) + Math.pow(toY - fromY, 2)),
				free = hit == null ? length : hit.distance;
			for (k in 0...SAMPLES) {
				var at = free * k / SAMPLES / length;
				check(inside(fromX + (toX - fromX) * at, fromY + (toY - fromY) * at) < .01, "a ray doesn't pass through a solid");
			}
			if (hit != null)
				check(Math.abs(inside(hit.x + hit.normalX * .01, hit.y + hit.normalY * .01)) < .011 + .5
					&& inside(hit.x - hit.normalX * .01, hit.y - hit.normalY * .01) > 0,
					"a ray meets a solid at its edge, its normal out of it");
			var radius = between(0, 30);
			var found = scene.world.findColliders(fromX, fromY, radius);
			for (i in 0...still.length) {
				var deep = depth(fromX, fromY, 0, 0, radius + 1e-9, stillCorners[i], radii[i]);
				if (Math.abs(deep) > 1e-6)
					check((deep > 0) == (found.indexOf(still[i]) >= 0), "a circle returns the colliders it reaches");
			}
		}
	}

	static function world(seed:Int, steps:Int):Void {
		random = new Random(seed);
		tileCorners = [];
		var tiles:Null<TileLayer2d> = null;
		if (seed % 3 == 0) {
			tiles = Collision2dTests.tileWorld([
				for (_ in 0...12) [for (_ in 0...12) random.nextFloat() < .35 ? "#" : "."].join("")
			]);
			tiles.transform.position.set(-60, -60);
			if (seed % 2 == 0) {
				tiles.transform.rotation = between(-3, 3);
				tiles.transform.scale.set(between(.6, 1.6), between(-1.6, -.6));
				tiles.transform.position.set(between(-40, 40), between(-40, 40));
			}
			var matrix = tiles.computeWorld();
			for (row in 0...12)
				for (column in 0...12)
					if (tiles.getCell(column, row) != 0)
						tileCorners.push([
							for (at in [[0, 0], [1, 0], [1, 1], [0, 1]])
								matrix.transformPoint((column + at[0]) * 10, (row + at[1]) * 10)
						]);
		} else
			Collision2dTests.start();
		var scene = Collision2dTests.scene;
		still = [];
		function keep(collider:Collider2d):Collider2d {
			still.push(collider);
			return collider;
		}
		for (side in [-1, 1]) {
			keep(Collision2dTests.solid(new RectangleShape(ARENA * 2 + 2, 1), 0, side * ARENA));
			keep(Collision2dTests.solid(new RectangleShape(1, ARENA * 2 + 2), side * ARENA, 0));
		}
		for (_ in 0...10) {
			var shape = random.nextFloat() < .3 ? new CircleShape(between(3, 30)) : new RectangleShape(between(2, 90), between(2, 60));
			var collider = keep(Collision2dTests.solid(shape, between(-ARENA, ARENA), between(-ARENA, ARENA), random.nextFloat() < .3 ? 0 : between(-4, 4)));
			if (random.nextFloat() < .3)
				collider.transform.scale.set(between(-2, 2), between(.3, 1.5));
		}
		stillCorners = [for (collider in still) corners(collider)];
		var oneWay = Collision2dTests.solid(new RectangleShape(80, 8), between(-100, 100), between(-100, 100), between(-.5, .5));
		oneWay.oneWay = true;
		var moving = [];
		if (seed % 2 == 0)
			for (_ in 0...3)
				moving.push(Collision2dTests.solid(new RectangleShape(between(10, 60), between(4, 20)), between(-100, 100), between(-100, 100),
					between(-.5, .5)));
		var bodies = [];
		while (bodies.length < 8) {
			var shape = random.nextFloat() < .5 ? new CircleShape(between(1, 9)) : new RectangleShape(between(2, 18), between(2, 18));
			var body = Collision2dTests.body(shape, between(-ARENA, ARENA), between(-ARENA, ARENA));
			var touchesMoving = false;
			for (collider in moving)
				if (Math.abs(collider.transform.position.x - body.transform.position.x) < 60
					&& Math.abs(collider.transform.position.y - body.transform.position.y) < 60)
					touchesMoving = true;
			if (inside(body) > 0 || touchesMoving) {
				body.dispose();
				continue;
			}
			body.gravity = random.nextFloat() < .5 ? 0 : 900;
			body.pushable = random.nextFloat() < .4;
			if (random.nextFloat() < .3)
				body.maxSlope = between(0, 1.7);
			bodies.push(body);
		}
		look(scene);
		// In half the worlds of tiles that aren't turned, the tiles move, and as the moving colliders, a body may be pressed into them.
		var tilesMove = tiles != null && seed % 2 == 1;
		if (tilesMove)
			tileCorners = [];
		var speeds = [for (_ in bodies) Math.pow(10, between(1, 4.5))];
		for (k in 0...steps) {
			for (i in 0...moving.length) {
				var position = moving[i].transform.position;
				position.x += (i - 1) * 2 + (k % 40 < 20 ? 1.5 : -1.5);
				position.y += k % 20 < 10 ? -2 : 2;
				if (i == 2)
					moving[i].transform.rotation += .02;
			}
			if (tilesMove) {
				tiles.transform.position.x += k % 40 < 20 ? 1 : -1;
				tiles.transform.position.y += k % 20 < 10 ? -1.5 : 1.5;
			}
			var most = [];
			for (i in 0...bodies.length) {
				var body = bodies[i], velocity = body.velocity;
				if (k % 8 == 0) {
					velocity.x = between(-speeds[i], speeds[i]);
					if (body.gravity == 0 || random.nextFloat() < .3)
						velocity.y = between(-speeds[i], speeds[i]);
				}
				most.push(Math.sqrt(velocity.x * velocity.x + Math.pow(velocity.y + body.gravity / 60, 2)));
			}
			Collision2dTests.step();
			for (i in 0...bodies.length) {
				var body = bodies[i], position = body.transform.position;
				if (Math.abs(position.x) > ARENA || Math.abs(position.y) > ARENA)
					throw 'world $seed, step $k: body $i passed out at ${position.x}, ${position.y}, a speed of ${speeds[i]}';
				var deep = inside(body);
				if (deep > INSIDE)
					throw 'world $seed, step $k: body $i (${body.shape}, gravity ${body.gravity}) is $deep inside a solid at ${position.x}, ${position.y}';
				var speed = body.velocity.length;
				if (speed > most[i] + 1e-9)
					throw 'world $seed, step $k: body $i gained speed, $speed from ${most[i]}';
				checks++;
				add(position.x);
				add(position.y);
				add(body.velocity.x);
				add(body.velocity.y);
				add((body.grounded ? 1 : 0) + body.blockedX * 4 + body.blockedY * 16);
			}
		}
	}

	static function main():Void {
		var count = 12;
		#if long count = 3000; #end
		for (seed in 0...count)
			world(seed, 80);
		#if !long
		check(hash == RECORDED, 'the worlds\' hash is $hash, not the one recorded');
		#end
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
