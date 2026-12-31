package helix.gyre.collision;

import helix.gyre.Performance;
import helix.geometry.Ray3d;
import helix.math.Matrix4;
import helix.math.Trig;

/** A 3D layer's colliders: where they are, in a grid, their step, and their queries. */
@:noCompletion
@:access(helix.gyre)
@:allow(helix.gyre)
class Colliders3d {
	// Every collider created and not disposed, in their order; one disposed is dropped at the end of a step.
	static final live:Array<Collider3d> = [];
	// Whether the colliders' places were read since the scene's code ran last, and a collider was created.
	static var synced = false;
	// The shapes of a collider that a query reaches (shapesOf), and their count.
	static final near:Array<WorldShape3d> = [];
	// The count of steps executed.
	static var stepIndex = 0;
	// The layers stepped, each once.
	static final stepped:Array<Colliders3d> = [];
	// The touches that began or ended in the step: the two colliders and whether it began, and their count.
	static final firsts:Array<Null<Collider3d>> = [];
	static final seconds:Array<Null<Collider3d>> = [];
	static final begins:Array<Bool> = [];
	static var eventCount = 0;
	// A collider's world matrix, and a body's parent's and its inverse.
	static final matrix = new Matrix4();
	static final parentWorld = new Matrix4();
	static final parentInverse = new Matrix4();
	// The colliders a query found, and those found around one pushed.
	static final found:Array<Collider3d> = [];
	static final others:Array<Collider3d> = [];

	// The layer.
	final layer:SceneLayer3d;
	// Its colliders by their places, the bodies apart: a crowd's search for its neighbors doesn't visit the level.
	final grid = new ColliderGrid3d();
	final bodies = new ColliderGrid3d();
	// Whether it has a trigger, as its step reads them.
	var hasTrigger = false;
	// The step it was last found in.
	var listedAt = -1;

	// The layer's solids, as a number of their own: another once one is added, removed, moved or set otherwise.
	var solidsAt = 0;

	static var solidsCount = 0;

	function new(layer:SceneLayer3d) {
		this.layer = layer;
		changeSolids();
	}

	inline function changeSolids():Void
		solidsAt = ++solidsCount;

	// The grid a collider is listed in.
	inline function gridOf(collider:Collider3d):ColliderGrid3d
		return collider.isBody ? bodies : grid;

	// A layer's colliders.
	static function of(layer:SceneLayer3d):Colliders3d {
		if (layer.colliders == null)
			layer.colliders = new Colliders3d(layer);
		return layer.colliders;
	}

	// Whether two colliders meet.
	static function meet(first:Collider3d, second:Collider3d):Bool
		return first.mask & second.group != 0 && second.mask & first.group != 0 && !first.disposed && !second.disposed && !first.isAbove(second)
			&& !second.isAbove(first);

	// Reads every collider's place.
	static function sync():Void {
		synced = true;
		for (collider in live)
			place(collider);
	}

	// Reads a collider's layer, and its place when a transform above it changed.
	static function place(collider:Collider3d):Void {
		if (collider.disposed || !collider.enabled) {
			leave(collider);
			return;
		}
		var node:Node3d = collider;
		var kept = collider.kept, count = 0, changed = false;
		while (true) {
			var transform = node.transform;
			var position = transform.position,
				rotation = transform.rotation,
				scale = transform.scale;
			if (count + 10 > kept.length) {
				for (_ in 0...10)
					kept.push(Math.NaN);
			}
			if (kept[count] != position.x || kept[count + 1] != position.y || kept[count + 2] != position.z || kept[count + 3] != rotation.x
				|| kept[count + 4] != rotation.y || kept[count + 5] != rotation.z || kept[count + 6] != rotation.w || kept[count + 7] != scale.x
				|| kept[count + 8] != scale.y || kept[count + 9] != scale.z) {
				changed = true;
				kept[count] = position.x;
				kept[count + 1] = position.y;
				kept[count + 2] = position.z;
				kept[count + 3] = rotation.x;
				kept[count + 4] = rotation.y;
				kept[count + 5] = rotation.z;
				kept[count + 6] = rotation.w;
				kept[count + 7] = scale.x;
				kept[count + 8] = scale.y;
				kept[count + 9] = scale.z;
			}
			count += 10;
			if (node.parent == null)
				break;
			node = node.parent;
		}
		if (count != collider.keptCount) {
			collider.keptCount = count;
			changed = true;
		}
		if (node.rootOf == null) {
			leave(collider);
			return;
		}
		var layer:SceneLayer3d = cast node.rootOf;
		var colliders = of(layer);
		if (collider.colliders != colliders) {
			leave(collider);
			collider.colliders = colliders;
			changed = true;
		}
		var revision = collider.shape != null ? collider.shape.revision() : 0;
		if (collider.keptShape != collider.shape || collider.keptChanges != revision) {
			collider.keptShape = collider.shape;
			collider.keptChanges = revision;
			changed = true;
		}
		if (changed)
			shape(collider);
	}

	// A collider leaves its layer's.
	static function leave(collider:Collider3d):Void {
		if (collider.colliders == null)
			return;
		collider.colliders.gridOf(collider).remove(collider);
		if (!collider.isBody)
			collider.colliders.changeSolids();
		collider.colliders = null;
		collider.move.forget();
	}

	// A collider's shape placed in the layer's units. A body's stays upright, each side scaled by its own axis; a sphere's radius by the
	// largest axis; a capsule's radius by the larger of x and z, and its height by y.
	static function shape(collider:Collider3d):Void {
		var world = collider.computeWorld(matrix);
		var xx = collider.xx = world.m0,
			xy = collider.xy = world.m1,
			xz = collider.xz = world.m2;
		var yx = collider.yx = world.m4,
			yy = collider.yy = world.m5,
			yz = collider.yz = world.m6;
		var zx = collider.zx = world.m8,
			zy = collider.zy = world.m9,
			zz = collider.zz = world.m10;
		collider.tx = world.m12;
		collider.ty = world.m13;
		collider.tz = world.m14;
		var lx = Math.sqrt(xx * xx + xy * xy + xz * xz),
			ly = Math.sqrt(yx * yx + yy * yy + yz * yz),
			lz = Math.sqrt(zx * zx + zy * zy + zz * zz);
		if (collider.shape != null)
			collider.shape.place(collider, lx, ly, lz);
		else
			collider.worldShape.valid = false;
		// A trigger that moves doesn't change the solids: one that becomes solid does, as the step reads it.
		if (!collider.isBody && !(collider.isTrigger && collider.keptTrigger))
			collider.colliders.changeSolids();
		list(collider);
	}

	// A collider listed in its layer's grid where it is now, when its shape is tested.
	static function list(collider:Collider3d):Void {
		var grid = collider.colliders.gridOf(collider);
		if (collider.worldShape.valid)
			grid.place(collider);
		else
			grid.remove(collider);
	}

	// Executes a step of a scene: its solids' moves, its bodies' and their touches. While it is paused, of its bodies that run Always
	// alone.
	static function step(scene:Scene, seconds:Float, paused:Bool):Void {
		sync();
		stepIndex++;
		eventCount = 0;
		var count = 0;
		// Not an iterator of live, which a callback may add to.
		for (i in 0...live.length) {
			var colliders = live[i].colliders;
			if (colliders == null || colliders.layer.scene != scene || colliders.listedAt == stepIndex)
				continue;
			colliders.listedAt = stepIndex;
			if (count < stepped.length)
				stepped[count] = colliders;
			else
				stepped.push(colliders);
			count++;
		}
		for (i in 0...count) {
			stepped[i].advance(seconds, paused);
			stepped[i] = null;
		}
		endTouches();
		synced = false;
		tell();
		synced = false;
	}

	// Executes the layer's step.
	function advance(seconds:Float, paused:Bool):Void {
		hasTrigger = false;
		var bodyCount = 0, colliderCount = 0, crowd = false, parents = false, total = live.length;
		for (i in 0...total) {
			var collider = live[i];
			if (collider.colliders != this)
				continue;
			colliderCount++;
			if (!collider.isBody) {
				hasTrigger = hasTrigger || collider.isTrigger;
				if (collider.isTrigger != collider.keptTrigger
					|| collider.oneWay != collider.keptOneWay
					|| collider.group != collider.keptGroup
					|| collider.mask != collider.keptMask) {
					collider.keptTrigger = collider.isTrigger;
					collider.keptOneWay = collider.oneWay;
					collider.keptGroup = collider.group;
					collider.keptMask = collider.mask;
					changeSolids();
				}
				collider.move.follow(collider, collider.worldShape.valid);
				continue;
			}
			var body:Body3d = cast collider;
			if (paused && body.effectiveProcessMode() != Always)
				continue;
			if (!WorldShape3d.finite(body.tx) || !WorldShape3d.finite(body.ty) || !WorldShape3d.finite(body.tz))
				continue;
			bodyCount++;
			body.ran = stepIndex;
			body.ranCount++;
			body.px = body.startX = body.tx;
			body.py = body.startY = body.ty;
			body.pz = body.startZ = body.tz;
			if (body.pushable)
				crowd = true;
			if (body.children.length > 0)
				parents = true;
		}
		Performance.countStep(bodyCount, colliderCount);
		if (bodyCount == 0)
			return;
		for (i in 0...total)
			if (runs(live[i])) {
				Motion3d.begin(cast live[i]);
				Motion3d.carry();
				Motion3d.end();
				moveTo(cast live[i]);
			}
		for (i in 0...total) {
			var collider = live[i];
			if (collider.colliders == this && collider.move.moved && !collider.isTrigger)
				pushBodies(collider);
		}
		for (i in 0...total)
			if (runs(live[i])) {
				var body:Body3d = cast live[i];
				if (body.rests && restsStill(body)) {
					rest(body);
					continue;
				}
				body.rests = false;
				Motion3d.begin(body);
				Motion3d.bringOut();
				Motion3d.advance(seconds);
				Motion3d.end();
				moveTo(body);
			}
		if (crowd) {
			push(total);
			for (i in 0...total)
				if (runs(live[i])) {
					var body:Body3d = cast live[i];
					if (body.px == body.crowdX && body.py == body.crowdY && body.pz == body.crowdZ)
						continue;
					body.rests = false;
					Motion3d.begin(body);
					Motion3d.spread();
					Motion3d.end();
					list(body);
				}
		}
		for (i in 0...total)
			if (runs(live[i]))
				write(cast live[i]);
		if (parents)
			for (i in 0...total) {
				var collider = live[i];
				if (collider.colliders == this && !collider.isBody)
					place(collider);
			}
		for (i in 0...total)
			if (runs(live[i]))
				findTouches(cast live[i]);
	}

	// Whether a collider is a body of the layer moved in this step.
	inline function runs(collider:Collider3d):Bool
		return collider.isBody && collider.colliders == this && (cast collider : Body3d).ran == stepIndex;

	// Writes the shapes of a collider that a box reaches to near, and returns their count: its shape, or a mesh's triangles.
	static function shapesOf(collider:Collider3d, left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float):Int {
		var shape = collider.worldShape;
		if (shape.kind == WorldShape3d.MESH)
			return collider.keptShape.gather(collider, left, bottom, back, right, top, front, near, 0);
		if (near.length == 0)
			near.push(shape);
		else
			near[0] = shape;
		return 1;
	}

	// The bodies that a moved solid reaches on its way are pushed out of its way: those within its reach around where it was and where
	// it is.
	function pushBodies(collider:Collider3d):Void {
		var shape = collider.worldShape, move = collider.move;
		// From its node, which its move is of, to the farthest corner of its box: a mesh's box may be away from its node.
		var rx = shape.ax + Math.abs(shape.x - collider.tx),
			ry = shape.ay + Math.abs(shape.y - collider.ty),
			rz = shape.az + Math.abs(shape.z - collider.tz);
		var reach = Math.sqrt(rx * rx + ry * ry + rz * rz);
		var oldX = move.fromX, oldY = move.fromY, oldZ = move.fromZ;
		if (!WorldShape3d.finite(oldX) || !WorldShape3d.finite(oldY) || !WorldShape3d.finite(oldZ) || !WorldShape3d.finite(reach))
			return;
		var count = bodies.find(Math.min(shape.x - shape.ax, oldX - reach), Math.min(shape.y - shape.ay, oldY - reach),
			Math.min(shape.z - shape.az, oldZ - reach), Math.max(shape.x + shape.ax, oldX + reach), Math.max(shape.y + shape.ay, oldY + reach),
			Math.max(shape.z + shape.az, oldZ + reach), others);
		for (i in 0...count) {
			var other = others[i];
			if (!runs(other) || !meet(collider, other))
				continue;
			Motion3d.begin(cast other);
			Motion3d.pushBy(collider);
			Motion3d.end();
			moveTo(cast other);
		}
	}

	// Whether a body that ended its last step where it began it, standing, would do so again: it, its velocity and the solids are as they
	// were.
	function restsStill(body:Body3d):Bool {
		var shape = body.worldShape, velocity = body.velocity;
		return body.clearAt == solidsAt && body.px == body.clearX && body.py == body.clearY && body.pz == body.clearZ && velocity.x == 0 && velocity.y == 0
			&& velocity.z == 0 && body.gravity == body.restGravity && body.groundY == body.restGroundY && body.grounded && shape.ax == body.clearWide
			&& shape.ay == body.clearTall && shape.az == body.clearDeep && body.gatheredGroup == body.group && body.gatheredMask == body.mask;
	}

	// A resting body's step: where it was, touching the solids it touched.
	static function rest(body:Body3d):Void {
		body.ranResting = stepIndex;
		var touched = body.touched, touchedAt = body.touchedAt;
		for (i in 0...touched.length)
			if (!touched[i].isBody && !touched[i].isTrigger)
				touchedAt[i] = stepIndex;
	}

	// A body's shape moved to where the body is.
	static function moveTo(body:Body3d):Void {
		var shape = body.worldShape;
		if (shape.x == body.px && shape.y == body.py && shape.z == body.pz)
			return;
		shape.moveTo(body.px, body.py, body.pz);
		list(body);
	}

	// The pairs of bodies that may push each other, and their count.
	static final pushers:Array<Null<Body3d>> = [];
	static final pushed:Array<Null<Body3d>> = [];
	static var pairCount = 0;
	// How many times the pairs are parted in a step: a crowd pressed together requires more than once.
	static inline final PARTINGS = 4;

	// Parts the bodies that overlap, when one is pushable: their places alone, as the walls between are met after.
	function push(total:Int):Void {
		pairCount = 0;
		for (i in 0...total)
			if (runs(live[i])) {
				var body:Body3d = cast live[i];
				body.crowdX = body.px;
				body.crowdY = body.py;
				body.crowdZ = body.pz;
				var shape = body.worldShape;
				if (shape.valid)
					findPairs(body, shape);
			}
		for (_ in 0...PARTINGS)
			for (i in 0...pairCount)
				part(pushers[i], pushed[i]);
		for (i in 0...pairCount) {
			pushers[i].worldShape.moveTo(pushers[i].px, pushers[i].py, pushers[i].pz);
			pushed[i].worldShape.moveTo(pushed[i].px, pushed[i].py, pushed[i].pz);
			pushers[i] = pushed[i] = null;
		}
	}

	function findPairs(body:Body3d, shape:WorldShape3d):Void {
		// A little farther than it reaches, as the pairs move.
		var wide = shape.ax * 1.25,
			tall = shape.ay * 1.25,
			deep = shape.az * 1.25;
		var count = bodies.find(shape.x - wide, shape.y - tall, shape.z - deep, shape.x + wide, shape.y + tall, shape.z + deep, found);
		for (i in 0...count) {
			if (found[i] == body)
				continue;
			var other:Body3d = cast found[i];
			if (!(body.pushable || (other.pushable && runs(other))) || !meet(body, other))
				continue;
			// A pair that both move is listed by the earlier.
			if (other.ran == stepIndex && other.serial < body.serial)
				continue;
			if (pairCount < pushers.length) {
				pushers[pairCount] = body;
				pushed[pairCount] = other;
			} else {
				pushers.push(body);
				pushed.push(other);
			}
			pairCount++;
		}
	}

	// A body's reach from its middle across, along a direction of x and z of length 1.
	static inline function reachAcross(shape:WorldShape3d, dx:Float, dz:Float):Float
		return shape.kind == WorldShape3d.BOX ? Math.abs(shape.ux) * Math.abs(dx) + Math.abs(shape.wz) * Math.abs(dz) : shape.radius;

	// Parts two bodies, each by half, or the one that is pushable.
	static function part(first:Body3d, second:Body3d):Void {
		var shape = first.worldShape, other = second.worldShape;
		var moves = second.ran == stepIndex;
		if (!moves) {
			second.px = other.x;
			second.py = other.y;
			second.pz = other.z;
		}
		other.moveTo(second.px, second.py, second.pz);
		var dx = first.px - second.px,
			dy = first.py - second.py,
			dz = first.pz - second.pz;
		var apart = 0., nx = 0., ny = 0., nz = 0.;
		// The later body moves away from one in the same place along a way of their own.
		var later = first.serial > second.serial ? 1 : -1;
		var angle = (first.serial + second.serial) * 2.399963;
		if (first.gravity != 0 || second.gravity != 0) {
			var across = Math.sqrt(dx * dx + dz * dz);
			if (across > 0) {
				nx = dx / across;
				nz = dz / across;
			} else {
				nx = Trig.cos(angle) * later;
				nz = Trig.sin(angle) * later;
			}
			apart = across - reachAcross(shape, nx, nz) - reachAcross(other, nx, nz);
			if (shape.y + shape.ay <= other.y - other.ay || other.y + other.ay <= shape.y - shape.ay)
				return;
		} else {
			apart = other.separation(first.px, first.py, first.pz, Motion3d.halfX(shape), Motion3d.halfY(shape), Motion3d.halfZ(shape),
				Motion3d.halfSegment(shape), shape.kind == WorldShape3d.BOX ? 0 : shape.radius);
			nx = WorldShape3d.normalX;
			ny = WorldShape3d.normalY;
			nz = WorldShape3d.normalZ;
			if (dx == 0 && dy == 0 && dz == 0) {
				// In one place: a way of their own.
				var lean = Trig.cos(angle * 1.618034) * .5;
				var flat = Math.sqrt(1 - lean * lean);
				nx = Trig.cos(angle) * flat * later;
				ny = lean * later;
				nz = Trig.sin(angle) * flat * later;
			} else if (nx * dx + ny * dy + nz * dz == 0) {
				nx = Math.abs(nx) * later;
				ny = Math.abs(ny) * later;
				nz = Math.abs(nz) * later;
			}
		}
		var least = Math.min(shape.ax, Math.min(shape.ay, shape.az));
		if (apart > -least / 256)
			return;
		var share = first.pushable ? (second.pushable && moves ? .5 : 1) : 0;
		first.px -= nx * apart * share;
		first.py -= ny * apart * share;
		first.pz -= nz * apart * share;
		if (second.pushable && moves) {
			second.px += nx * apart * (1 - share);
			second.py += ny * apart * (1 - share);
			second.pz += nz * apart * (1 - share);
		}
	}

	// A body's transform set to where it moved.
	static function write(body:Body3d):Void {
		var shape = body.worldShape;
		body.clearAt = body.colliders.solidsAt;
		body.clearX = body.px;
		body.clearY = body.py;
		body.clearZ = body.pz;
		body.clearWide = shape.ax;
		body.clearTall = shape.ay;
		body.clearDeep = shape.az;
		var velocity = body.velocity;
		body.rests = (body.ranResting == stepIndex || (body.checkedAt == stepIndex && body.wasClear))
			&& body.grounded
			&& !body.wedged
			&& body.gravity > 0
			&& velocity.x == 0
			&& velocity.y == 0
			&& velocity.z == 0
			&& shape.valid
			&& body.px == body.startX
			&& body.py == body.startY
			&& body.pz == body.startZ;
		body.restGravity = body.gravity;
		body.restGroundY = body.groundY;
		if (body.px == body.startX && body.py == body.startY && body.pz == body.startZ)
			return;
		var position = body.transform.position;
		var parent = body.parent;
		var world = parent.computeWorld(parentWorld);
		if (world.m0 == 1 && world.m1 == 0 && world.m2 == 0 && world.m4 == 0 && world.m5 == 1 && world.m6 == 0 && world.m8 == 0 && world.m9 == 0
			&& world.m10 == 1)
			position.set(body.px - world.m12, body.py - world.m13, body.pz - world.m14);
		else if (world.invert(parentInverse) != null)
			parentInverse.transformPoint(body.px, body.py, body.pz, position);
	}

	// The colliders a body touches: the solids by the shapes its moves gathered, when they were near where it is now, and the others by
	// the grids.
	function findTouches(body:Body3d):Void {
		var shape = body.worldShape;
		if (!shape.valid)
			return;
		var path = body.path, pathCount = body.pathCount;
		var left = body.px, right = body.px, bottom = body.py, top = body.py, back = body.pz, front = body.pz;
		for (i in 0...pathCount) {
			var x = path[i * 3], y = path[i * 3 + 1], z = path[i * 3 + 2];
			if (x < left)
				left = x;
			if (x > right)
				right = x;
			if (y < bottom)
				bottom = y;
			if (y > top)
				top = y;
			if (z < back)
				back = z;
			if (z > front)
				front = z;
		}
		// A body that moved less than half its size can't pass through another unseen: it is tested where it is.
		var size = Math.min(shape.ax, Math.min(shape.ay, shape.az));
		var fast = right - left > size || top - bottom > size || front - back > size;
		var skin = Math.min(size / 64, 1 / 32);
		var hx = Motion3d.halfX(shape),
			hy = Motion3d.halfY(shape),
			hz = Motion3d.halfZ(shape),
			hs = Motion3d.halfSegment(shape);
		var r = shape.kind == WorldShape3d.BOX ? 0 : shape.radius;
		var pad = size;
		if (!fast) {
			left = right = body.px;
			bottom = top = body.py;
			back = front = body.pz;
			pad = skin;
		}
		left -= shape.ax + pad;
		right += shape.ax + pad;
		bottom -= shape.ay + pad;
		top += shape.ay + pad;
		back -= shape.az + pad;
		front += shape.az + pad;
		var solidsRead = body.rests && body.ranResting == stepIndex || touchGathered(body, shape, skin, hx, hy, hz, hs, r);
		var count = solidsRead && !hasTrigger ? 0 : grid.find(left, bottom, back, right, top, front, found);
		count = bodies.find(left, bottom, back, right, top, front, found, count);
		for (i in 0...count) {
			var other = found[i];
			if (other == body || touchedNow(body, other) || !meet(body, other))
				continue;
			if (other.isBody) {
				// The earlier of two that both moved has tested the pair, but for what this one passed on its way.
				if (!fast && other.serial < body.serial && (cast other : Body3d).ran == stepIndex)
					continue;
			} else if (solidsRead && !other.isTrigger)
				continue;
			var otherShape = other.worldShape;
			// A solid is touched beside it, and what is passed through by an overlap.
			var within = !other.isTrigger && !other.isBody ? skin / 2 : -skin / 8;
			if (otherShape.kind == WorldShape3d.MESH) {
				// A mesh's triangles: touched beside one, as a solid, or crossed on the body's way, as a trigger.
				var swept = fast && other.isTrigger;
				var ex = shape.ax + size,
					ey = shape.ay + size,
					ez = shape.az + size;
				var shapeCount = 0;
				if (swept)
					shapeCount = shapesOf(other, left - ex, bottom - ey, back - ez, right + ex, top + ey, front + ez);
				else {
					ex = shape.ax + skin;
					ey = shape.ay + skin;
					ez = shape.az + skin;
					shapeCount = shapesOf(other, body.px - ex, body.py - ey, body.pz - ez, body.px + ex, body.py + ey, body.pz + ez);
				}
				if (touchesAny(shapeCount, body, other, within, swept, hx, hy, hz, hs, r))
					touch(body, other);
				continue;
			}
			if (otherShape.separation(body.px, body.py, body.pz, hx, hy, hz, hs, r) < within) {
				touch(body, other);
				continue;
			}
			if (!fast || (!other.isTrigger && !other.isBody))
				continue;
			WorldShape3d.tolerance = 0;
			for (k in 1...pathCount) {
				var x = path[k * 3 - 3],
					y = path[k * 3 - 2],
					z = path[k * 3 - 1];
				if (otherShape.sweep(x, y, z, hx, hy, hz, hs, r, path[k * 3] - x, path[k * 3 + 1] - y, path[k * 3 + 2] - z)
					&& WorldShape3d.hitAt < 1) {
					touch(body, other);
					break;
				}
			}
		}
	}

	// The solids a body touches found among the shapes its moves gathered. False when those aren't all that are near it now.
	function touchGathered(body:Body3d, shape:WorldShape3d, skin:Float, hx:Float, hy:Float, hz:Float, hs:Float, r:Float):Bool {
		var ex = shape.ax + skin, ey = shape.ay + skin, ez = shape.az + skin;
		var x = body.px, y = body.py, z = body.pz;
		if (body.gatheredAt != solidsAt || body.gatheredGroup != body.group || body.gatheredMask != body.mask || x - ex < body.gatheredLeft
			|| x + ex > body.gatheredRight || y - ey < body.gatheredBottom || y + ey > body.gatheredTop || z - ez < body.gatheredBack
			|| z + ez > body.gatheredFront)
			return false;
		// A solid is touched beside it.
		var within = skin / 2,
			shapes = body.gatheredShapes,
			bounds = body.gatheredBounds;
		var round = (r + skin) * (r + skin);
		WorldShape3d.enough = within;
		for (i in 0...body.gatheredCount) {
			if (Motion3d.apart(bounds, i, x, y, z, hx, hy + hs, hz) > round)
				continue;
			var solid = shapes[i], owner = solid.owner;
			if (!touchedNow(body, owner) && solid.separation(x, y, z, hx, hy, hz, hs, r) < within && meet(body, owner))
				touch(body, owner);
		}
		WorldShape3d.enough = Math.POSITIVE_INFINITY;
		return true;
	}

	// Whether a body touches any of the shapes found (near): beside or inside one, or, when swept, crossing one on its way.
	static function touchesAny(count:Int, body:Body3d, other:Collider3d, within:Float, swept:Bool, hx:Float, hy:Float, hz:Float, hs:Float, r:Float):Bool {
		var touches = false;
		WorldShape3d.enough = within;
		for (k in 0...count)
			if (near[k].separation(body.px, body.py, body.pz, hx, hy, hz, hs, r) < within) {
				touches = true;
				break;
			}
		WorldShape3d.enough = Math.POSITIVE_INFINITY;
		if (touches)
			return true;
		if (!swept)
			return false;
		var path = body.path;
		WorldShape3d.tolerance = 0;
		for (k in 0...count)
			for (j in 1...body.pathCount) {
				var x = path[j * 3 - 3],
					y = path[j * 3 - 2],
					z = path[j * 3 - 1];
				if (near[k].sweep(x, y, z, hx, hy, hz, hs, r, path[j * 3] - x, path[j * 3 + 1] - y, path[j * 3 + 2] - z)
					&& WorldShape3d.hitAt < 1)
					return true;
			}
		return false;
	}

	// Whether a body was found touching a collider in this step, such as the ground it was placed on.
	static function touchedNow(body:Body3d, other:Collider3d):Bool {
		if (other.isBody)
			return false;
		var touched = body.touched;
		for (i in 0...touched.length)
			if (touched[i] == other)
				return body.touchedAt[i] == stepIndex;
		return false;
	}

	// A body touches another collider in this step.
	static function touch(body:Body3d, other:Collider3d):Void {
		var owner = body, partner = other;
		if (other.isBody && other.serial < body.serial) {
			owner = cast other;
			partner = body;
		}
		var touched = owner.touched;
		for (i in 0...touched.length)
			if (touched[i] == partner) {
				owner.touchedAt[i] = stepIndex;
				return;
			}
		touched.push(partner);
		owner.touchedAt.push(stepIndex);
		addEvent(owner, partner, true);
	}

	static function addEvent(first:Collider3d, second:Collider3d, began:Bool):Void {
		if (eventCount < firsts.length) {
			firsts[eventCount] = first;
			seconds[eventCount] = second;
			begins[eventCount] = began;
		} else {
			firsts.push(first);
			seconds.push(second);
			begins.push(began);
		}
		eventCount++;
	}

	// The touches that weren't found again in the step ended, and the disposed colliders dropped.
	static function endTouches():Void {
		var kept = 0;
		for (i in 0...live.length) {
			var collider = live[i];
			if (collider.isBody) {
				var body:Body3d = cast collider;
				var touched = body.touched, remaining = 0;
				for (k in 0...touched.length) {
					var partner = touched[k];
					var ended = body.touchedAt[k] != stepIndex
						&& (body.colliders == null
							|| partner.colliders == null
							|| body.ran == stepIndex
							|| (partner.isBody && (cast partner : Body3d).ran == stepIndex));
					if (ended) {
						addEvent(body, partner, false);
						continue;
					}
					touched[remaining] = partner;
					body.touchedAt[remaining] = body.touchedAt[k];
					remaining++;
				}
				touched.resize(remaining);
				body.touchedAt.resize(remaining);
			}
			if (!collider.disposed)
				live[kept++] = collider;
		}
		live.resize(kept);
	}

	// The touches that began and ended reported to their colliders.
	static function tell():Void {
		for (i in 0...eventCount) {
			var first = firsts[i], second = seconds[i];
			firsts[i] = seconds[i] = null;
			if (begins[i]) {
				if (!isPresent(first) || !isPresent(second)) {
					// A callback removed one first, so the touch didn't begin.
					forget(cast first, second);
					continue;
				}
				if (first.onEnter != null)
					first.onEnter(second);
				if (second.onEnter != null && !second.disposed)
					second.onEnter(first);
			} else {
				if (first.onExit != null && !first.disposed)
					first.onExit(second);
				if (second.onExit != null && !second.disposed)
					second.onExit(first);
			}
		}
	}

	// Whether a collider is in a layer and tested, now.
	static function isPresent(collider:Collider3d):Bool {
		if (collider.disposed || !collider.enabled)
			return false;
		var node:Node3d = collider;
		while (node.parent != null)
			node = node.parent;
		return node.rootOf != null;
	}

	static function forget(body:Body3d, partner:Collider3d):Void {
		var index = body.touched.indexOf(partner);
		if (index >= 0) {
			body.touched.splice(index, 1);
			body.touchedAt.splice(index, 1);
		}
	}

	// The colliders' places read again when they may have changed.
	static inline function refresh():Void
		if (!synced)
			sync();

	// The colliders a sphere reaches (SceneLayer3d.findColliders).
	function findAll(x:Float, y:Float, z:Float, radius:Float, mask:Int, out:Null<Array<Collider3d>>):Array<Collider3d> {
		refresh();
		if (out == null)
			out = [];
		var kept = 0;
		if (WorldShape3d.finite(x) && WorldShape3d.finite(y) && WorldShape3d.finite(z) && radius >= 0) {
			var count = grid.find(x - radius, y - radius, z - radius, x + radius, y + radius, z + radius, found);
			count = bodies.find(x - radius, y - radius, z - radius, x + radius, y + radius, z + radius, found, count);
			for (i in 0...count) {
				var collider = found[i];
				if (collider.group & mask == 0 || collider.disposed || !collider.enabled)
					continue;
				var count = shapesOf(collider, x - radius, y - radius, z - radius, x + radius, y + radius, z + radius),
					reached = false;
				for (k in 0...count)
					if (near[k].separation(x, y, z, 0, 0, 0, 0, radius) <= 0) {
						reached = true;
						break;
					}
				if (!reached)
					continue;
				if (kept < out.length)
					out[kept] = collider;
				else
					out.push(collider);
				kept++;
			}
		}
		out.resize(kept);
		return out;
	}

	// The first solid a ray meets (SceneLayer3d.castRay).
	function meetRay(ray:Ray3d, maxDistance:Float, mask:Int, out:Null<ColliderHit3d>):Null<ColliderHit3d> {
		refresh();
		var origin = ray.origin, direction = ray.direction;
		var x = origin.x, y = origin.y, z = origin.z;
		var length = Math.sqrt(direction.x * direction.x + direction.y * direction.y + direction.z * direction.z);
		if (!(length > 0) || !WorldShape3d.finite(length) || !(maxDistance > 0) || !WorldShape3d.finite(x) || !WorldShape3d.finite(y)
			|| !WorldShape3d.finite(z))
			return null;
		var far = maxDistance < 1e12 ? maxDistance : 1e12;
		var dx = direction.x / length * far,
			dy = direction.y / length * far,
			dz = direction.z / length * far;
		WorldShape3d.tolerance = 0;
		rayAt = Math.POSITIVE_INFINITY;
		rayShape = null;
		var count = grid.find(Math.min(x, x + dx), Math.min(y, y + dy), Math.min(z, z + dz), Math.max(x, x + dx), Math.max(y, y + dy), Math.max(z, z + dz),
			found);
		count = bodies.find(Math.min(x, x + dx), Math.min(y, y + dy), Math.min(z, z + dz), Math.max(x, x + dx), Math.max(y, y + dy), Math.max(z, z + dz),
			found, count);
		for (i in 0...count) {
			var collider = found[i];
			if (collider.isTrigger || collider.group & mask == 0 || collider.disposed || !collider.enabled)
				continue;
			var shape = collider.worldShape;
			if (shape.kind == WorldShape3d.MESH) {
				var count = collider.keptShape.gatherAlong(collider, x, y, z, dx, dy, dz, near, 0);
				for (k in 0...count)
					testRay(near[k], x, y, z, dx, dy, dz);
				continue;
			}
			shape.oneWay = collider.oneWay && !collider.isBody;
			shape.owner = collider;
			testRay(shape, x, y, z, dx, dy, dz);
		}
		if (rayShape == null)
			return null;
		if (out == null)
			out = new ColliderHit3d();
		out.collider = rayShape.owner;
		out.point.set(x + dx * rayAt, y + dy * rayAt, z + dz * rayAt);
		out.normal.set(rayX, rayY, rayZ);
		out.distance = far * rayAt;
		return out;
	}

	// The first shape a ray has met, when and its normal.
	static var rayShape:Null<WorldShape3d> = null;
	static var rayAt = 0.;
	static var rayX = 0.;
	static var rayY = 0.;
	static var rayZ = 0.;

	static function testRay(shape:WorldShape3d, x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Void {
		if (!shape.sweep(x, y, z, 0, 0, 0, 0, 0, dx, dy, dz))
			return;
		var at = WorldShape3d.hitAt;
		if (at > 1 || at >= rayAt || (shape.oneWay && WorldShape3d.normalY < Motion3d.GROUND))
			return;
		rayAt = at;
		rayShape = shape;
		rayX = WorldShape3d.normalX;
		rayY = WorldShape3d.normalY;
		rayZ = WorldShape3d.normalZ;
	}
}

/** The 3D layers' part of each fixed step (`CollisionSteps`): their bodies moved and their touches reported. */
@:noCompletion
@:allow(helix.gyre)
class Steps3d extends StepPart {
	function new()
		super(2);

	override function begin():Void
		Colliders3d.synced = false;

	override function step(scene:Scene, seconds:Float, paused:Bool):Void
		Colliders3d.step(scene, seconds, paused);
}
