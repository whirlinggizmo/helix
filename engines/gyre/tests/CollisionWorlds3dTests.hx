import helix.geometry.Ray3d;
import helix.gyre.Body3d;
import helix.gyre.Collider3d;
import helix.gyre.ColliderShape3d;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Random;
import helix.math.Vector3;
import helix.gyre.SphereShape;
import helix.gyre.CapsuleShape3d;
import helix.gyre.BoxShape;
import helix.gyre.BodyShape3d;

/** Checks Gyre's 3D arcade collision over worlds at random, each a closed arena of thin walls with boxes turned, scaled, mirrored and
	overlapping, spheres and capsules tilted, some of them moving or one-way, in which boxes, spheres and capsules of many sizes move at
	many speeds, with and without gravity, with a steepest ground and a step at random, some a crowd. After each step a body isn't inside
	a still solid, by a test of its own, hasn't passed out of the arena, and hasn't gained speed. Rays and spheres at random are compared
	with that test too. The places and velocities of every body are the same to the bit on every target: their hash is recorded. */
@:access(helix.gyre)
@:access(helix.gyre.collision)
@:access(Collision3dTests)
class CollisionWorlds3dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// How far inside a solid a body may be: a body's skin, and the ground's slack.
	static inline final INSIDE = .04;

	// Half the arena's side.
	static inline final ARENA = 20;

	// The hash of every world. Recorded; another is printed as it is found.
	static inline final RECORDED = 1553296060;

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

	// A solid as this test reads it: its world matrix, its core (a box's half sizes, a capsule's half height along its y, or a sphere's
	// middle) and its radius.
	static function solidOf(collider:Collider3d):Solid {
		var world = collider.computeWorld();
		var lx = new Vector3(world.m0, world.m1, world.m2).length,
			ly = new Vector3(world.m4, world.m5, world.m6).length,
			lz = new Vector3(world.m8, world.m9, world.m10).length;
		var middle = new Vector3(world.m12, world.m13, world.m14);
		var shape = collider.shape;
		if (Std.isOfType(shape, BoxShape)) {
			var box:BoxShape = cast shape;
			var w = box.width, h = box.height, d = box.depth;
			return {
				middle: middle,
				axes: [
					new Vector3(world.m0, world.m1, world.m2).scale(w / 2),
					new Vector3(world.m4, world.m5, world.m6).scale(h / 2),
					new Vector3(world.m8, world.m9, world.m10).scale(d / 2)
				],
				segment: new Vector3(),
				radius: 0
			};
		}
		if (Std.isOfType(shape, SphereShape)) {
			var r = (cast shape : SphereShape).radius;
			return {
				middle: middle,
				axes: [],
				segment: new Vector3(),
				radius: r * Math.max(lx, Math.max(ly, lz))
			};
		}
		var capsule:CapsuleShape3d = cast shape;
		var round = capsule.radius * Math.max(lx, lz);
		var half = Math.max(0, capsule.height * ly / 2 - round);
		return {
			middle: middle,
			axes: [],
			segment: new Vector3(world.m4, world.m5, world.m6).scale(half / ly),
			radius: round
		};
	}

	// A body as this test reads it: upright.
	static function bodyOf(body:Body3d):Solid {
		var p = body.transform.position;
		var middle = new Vector3(p.x, p.y, p.z);
		var shape = body.shape;
		if (Std.isOfType(shape, BoxShape)) {
			var box:BoxShape = cast shape;
			return {
				middle: middle,
				axes: [
					new Vector3(box.width / 2, 0, 0),
					new Vector3(0, box.height / 2, 0),
					new Vector3(0, 0, box.depth / 2)
				],
				segment: new Vector3(),
				radius: 0
			};
		}
		if (Std.isOfType(shape, SphereShape))
			return {
				middle: middle,
				axes: [],
				segment: new Vector3(),
				radius: (cast shape : SphereShape).radius
			};
		var capsule:CapsuleShape3d = cast shape;
		return {
			middle: middle,
			axes: [],
			segment: new Vector3(0, Math.max(0, capsule.height / 2 - capsule.radius), 0),
			radius: capsule.radius
		};
	}

	// The distance from a place to a box of half axes around a middle, by its own frame: the place moved into the box's coordinates and
	// clamped. Inside, below 0.
	static function toBox(q:Vector3, box:Solid):Float {
		var m = Matrix4.fromArray([
			box.axes[0].x, box.axes[0].y, box.axes[0].z, 0,
			box.axes[1].x, box.axes[1].y, box.axes[1].z, 0,
			box.axes[2].x, box.axes[2].y, box.axes[2].z, 0,
			 box.middle.x,  box.middle.y,  box.middle.z, 1
		]);
		var inverse = m.invert();
		var local = inverse.transformPoint(q.x, q.y, q.z);
		if (Math.abs(local.x) <= 1 && Math.abs(local.y) <= 1 && Math.abs(local.z) <= 1) {
			// Inside, below 0: the nearest face's distance, the axes perpendicular.
			return -Math.min((1 - Math.abs(local.x)) * box.axes[0].length,
				Math.min((1 - Math.abs(local.y)) * box.axes[1].length, (1 - Math.abs(local.z)) * box.axes[2].length));
		}
		var clamped = m.transformPoint(Math.max(-1, Math.min(1, local.x)), Math.max(-1, Math.min(1, local.y)), Math.max(-1, Math.min(1, local.z)));
		return clamped.distance(q);
	}

	// The distance from a place to a core: a box's, a segment's or a point's.
	static function toCore(q:Vector3, core:Solid):Float {
		if (core.axes.length > 0)
			return toBox(q, core);
		var s = core.segment, ss = s.lengthSquared;
		var t = ss > 0 ? Math.max(-1, Math.min(1, (q.x - core.middle.x) * s.x / ss + (q.y - core.middle.y) * s.y / ss + (q.z - core.middle.z) * s.z / ss)) : 0;
		return new Vector3(core.middle.x + s.x * t - q.x, core.middle.y + s.y * t - q.y, core.middle.z + s.z * t - q.z).length;
	}

	// The least distance between a segment's places and a core, by a search along the segment (the distance is convex along it).
	static function segmentToCore(middle:Vector3, segment:Vector3, core:Solid):Float {
		var low = -1., high = 1.;
		function at(t:Float):Float
			return toCore(new Vector3(middle.x + segment.x * t, middle.y + segment.y * t, middle.z + segment.z * t), core);
		for (_ in 0...60) {
			var a = low + (high - low) / 3, b = high - (high - low) / 3;
			if (at(a) < at(b))
				high = b;
			else
				low = a;
		}
		return at((low + high) / 2);
	}

	// How deep a body is inside a solid: two boxes by their separating axes, otherwise their cores' distance less their radii.
	static function depth(body:Solid, solid:Solid):Float {
		if (body.axes.length > 0 && solid.axes.length > 0) {
			var axes = body.axes.concat(solid.axes);
			for (a in body.axes)
				for (b in solid.axes)
					axes.push(a.cross(b));
			var least = Math.POSITIVE_INFINITY;
			var between = solid.middle.subtract(body.middle);
			for (axis in axes) {
				var length = axis.length;
				if (length < 1e-9)
					continue;
				var n = axis.scale(1 / length);
				var reach = 0.;
				for (a in body.axes)
					reach += Math.abs(a.dot(n));
				for (b in solid.axes)
					reach += Math.abs(b.dot(n));
				least = Math.min(least, reach - Math.abs(between.dot(n)));
			}
			return least;
		}
		var distance = if (body.axes.length > 0) segmentToCore(solid.middle, solid.segment, body); else segmentToCore(body.middle, body.segment, solid);
		return body.radius + solid.radius - distance;
	}

	static var still:Array<Collider3d>;
	static var stillSolids:Array<Solid>;

	// The deepest a body is inside what is still.
	static function inside(body:Body3d):Float {
		var read = bodyOf(body), deepest = 0.;
		for (solid in stillSolids)
			if (solid.middle.distance(read.middle) < 30)
				deepest = Math.max(deepest, depth(read, solid));
		return deepest;
	}

	// The deepest a place is inside what is still.
	static function placeInside(q:Vector3):Float {
		var point:Solid = {
			middle: q,
			axes: [],
			segment: new Vector3(),
			radius: 0
		};
		var deepest = Math.NEGATIVE_INFINITY;
		for (solid in stillSolids)
			deepest = Math.max(deepest, depth(point, solid));
		return deepest;
	}

	// The places tested along a ray.
	static inline final SAMPLES = #if long 100 #else 12 #end;

	// Rays and spheres at random, against the still solids by a test of its own.
	static function look(seed:Int):Void {
		var world = Collision3dTests.scene.world;
		var ray = new Ray3d();
		for (_ in 0...20) {
			var from = new Vector3(between(-ARENA, ARENA), between(-ARENA, ARENA), between(-ARENA, ARENA));
			var way = new Vector3(between(-1, 1), between(-1, 1), between(-1, 1));
			if (way.length < .1 || placeInside(from) > -.05)
				continue;
			way.normalize(way);
			// The still colliders alone are of group 2, the one-way and moving ones of 4.
			var hit = world.castRay(ray.set(from.x, from.y, from.z, way.x, way.y, way.z), 60, 2);
			var free = hit == null ? 60 : hit.distance;
			for (k in 0...SAMPLES) {
				var at = free * k / SAMPLES;
				check(placeInside(new Vector3(from.x + way.x * at, from.y + way.y * at, from.z + way.z * at)) < .001, "a ray doesn't pass through a solid");
			}
			if (hit != null) {
				var p = hit.point, n = hit.normal;
				var outside = placeInside(new Vector3(p.x + n.x * .01, p.y + n.y * .01, p.z + n.z * .01)),
					within = placeInside(new Vector3(p.x - n.x * .01, p.y - n.y * .01, p.z - n.z * .01));
				// Outside, another solid may be near: the place out of it isn't inside any.
				check(outside < 0 && within > 0,
					'world $seed: a ray meets a solid at its surface, its normal out of it: ${placeInside(p)}, $outside, $within at $p, $n from $from');
			}
			var radius = between(0, 4);
			var found = world.findColliders(from.x, from.y, from.z, radius, 2);
			var sphere:Solid = {
				middle: from,
				axes: [],
				segment: new Vector3(),
				radius: radius
			};
			for (i in 0...still.length) {
				var deep = depth(sphere, stillSolids[i]);
				if (Math.abs(deep) > 1e-6)
					check((deep > 0) == (found.indexOf(still[i]) >= 0), "a sphere returns the colliders it reaches");
			}
		}
	}

	static function solid(shape:ColliderShape3d, x:Float, y:Float, z:Float, turn:Float):Collider3d {
		var collider = Collision3dTests.solid(shape, x, y, z);
		if (turn != 0) {
			var axis = new Vector3(between(-1, 1), between(-1, 1), between(-1, 1));
			if (axis.length > .1)
				Quaternion.fromAxisAngle(axis.x, axis.y, axis.z, turn, collider.transform.rotation);
		}
		collider.group = 2;
		return collider;
	}

	static function world(seed:Int, steps:Int):Void {
		random = new Random(seed);
		Collision3dTests.start();
		still = [];
		function keep(collider:Collider3d):Collider3d {
			still.push(collider);
			return collider;
		}
		for (side in [-1, 1]) {
			keep(solid(new BoxShape(ARENA * 2 + 2, .2, ARENA * 2 + 2), 0, side * ARENA, 0, 0));
			keep(solid(new BoxShape(.2, ARENA * 2 + 2, ARENA * 2 + 2), side * ARENA, 0, 0, 0));
			keep(solid(new BoxShape(ARENA * 2 + 2, ARENA * 2 + 2, .2), 0, 0, side * ARENA, 0));
		}
		for (_ in 0...12) {
			var kind = random.nextFloat();
			var shape = kind < .25 ? new SphereShape(between(.3,
				3)) : kind < .5 ? new CapsuleShape3d(between(.2, 1.5), between(.5, 7)) : new BoxShape(between(.2, 9), between(.2, 6), between(.2, 9));
			var collider = keep(solid(shape, between(-ARENA, ARENA), between(-ARENA, ARENA), between(-ARENA, ARENA),
				random.nextFloat() < .3 ? 0 : between(-4, 4)));
			if (random.nextFloat() < .3)
				collider.transform.scale.set(between(-2, 2), between(.3, 1.5), between(.5, 2) * (random.nextFloat() < .5 ? -1 : 1));
		}
		// A slope to walk on, and a stair.
		keep(solid(new BoxShape(14, 1, 8), between(-8, 8), -ARENA + 3, between(-8, 8), between(.2, .9)));
		for (i in 0...4)
			keep(solid(new BoxShape(1, .25 * (i + 1), 4), 4 + i, -ARENA + .125 * (i + 1), 10, 0));
		stillSolids = [for (collider in still) solidOf(collider)];
		var oneWay = solid(new BoxShape(8, .8, 8), between(-10, 10), between(-10, 10), between(-10, 10), between(-.5, .5));
		oneWay.oneWay = true;
		oneWay.group = 4;
		var moving = [];
		if (seed % 2 == 0)
			for (_ in 0...3)
				moving.push(solid(new BoxShape(between(1, 6), between(.4, 2), between(1, 6)), between(-10, 10), between(-10, 10), between(-10, 10),
					between(-.5, .5)));
		for (collider in moving)
			collider.group = 4;
		var bodies = [];
		while (bodies.length < 8) {
			var kind = random.nextFloat();
			var shape = kind < .33 ? new SphereShape(between(.1,
				1)) : kind < .66 ? new CapsuleShape3d(between(.1, .8), between(.3, 2.5)) : new BoxShape(between(.2, 1.8), between(.2, 1.8), between(.2, 1.8));
			var body = Collision3dTests.body(shape, between(-ARENA + 2, ARENA - 2), between(-ARENA + 2, ARENA - 2), between(-ARENA + 2, ARENA - 2));
			var touchesMoving = false;
			for (collider in moving)
				if (collider.transform.position.distance(body.transform.position) < 12)
					touchesMoving = true;
			if (inside(body) > 0 || touchesMoving) {
				body.dispose();
				continue;
			}
			body.gravity = random.nextFloat() < .5 ? 0 : 20;
			body.pushable = random.nextFloat() < .4;
			if (random.nextFloat() < .3)
				body.maxSlope = between(0, 1.7);
			if (random.nextFloat() < .3)
				body.stepHeight = between(0, .6);
			bodies.push(body);
		}
		look(seed);
		var speeds = [for (_ in bodies) Math.pow(10, between(0, 3.5))];
		for (k in 0...steps) {
			for (i in 0...moving.length) {
				var position = moving[i].transform.position;
				position.x += (i - 1) * .2 + (k % 40 < 20 ? .15 : -.15);
				position.y += k % 20 < 10 ? -.2 : .2;
				if (i == 2)
					Quaternion.compose(moving[i].transform.rotation, Quaternion.fromAxisAngle(0, 1, 0, .03), moving[i].transform.rotation);
			}
			var most = [];
			for (i in 0...bodies.length) {
				var body = bodies[i], velocity = body.velocity;
				if (k % 8 == 0) {
					velocity.x = between(-speeds[i], speeds[i]);
					velocity.z = between(-speeds[i], speeds[i]);
					if (body.gravity == 0 || random.nextFloat() < .3)
						velocity.y = between(-speeds[i], speeds[i]);
				}
				most.push(Math.sqrt(velocity.x * velocity.x + Math.pow(velocity.y - body.gravity / 60, 2) + velocity.z * velocity.z));
			}
			Collision3dTests.step();
			for (i in 0...bodies.length) {
				var body = bodies[i], position = body.transform.position;
				if (Math.abs(position.x) > ARENA || Math.abs(position.y) > ARENA || Math.abs(position.z) > ARENA)
					throw 'world $seed, step $k: body $i passed out at $position, a speed of ${speeds[i]}';
				var deep = inside(body);
				if (deep > INSIDE)
					throw 'world $seed, step $k: body $i (${body.shape}, gravity ${body.gravity}) is $deep inside a solid at $position';
				var speed = body.velocity.length;
				if (speed > most[i] + 1e-9)
					throw 'world $seed, step $k: body $i gained speed, $speed from ${most[i]}';
				checks++;
				add(position.x);
				add(position.y);
				add(position.z);
				add(body.velocity.x);
				add(body.velocity.y);
				add(body.velocity.z);
				add((body.grounded ? 1 : 0) + body.blockedX * 4 + body.blockedY * 16 + body.blockedZ * 64);
			}
		}
	}

	static function main():Void {
		var count = 12;
		#if long count = 1000; #end
		for (seed in 0...count)
			world(seed, 80);
		#if !long
		if (hash != RECORDED)
			trace('the worlds\' hash is $hash');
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

/** A shape as the worlds' own test reads it: a middle, a core of a box's half axes or a segment's half, and a radius. */
typedef Solid = {
	/** The middle. */
	var middle:Vector3;

	/** A box's half axes, or empty. */
	var axes:Array<Vector3>;

	/** A capsule's half segment, or zero. */
	var segment:Vector3;

	/** The radius. */
	var radius:Float;
}
