package helix.gyre.collision;

import helix.math.Matrix3;
import helix.math.Trig;

/** A 2D layer's colliders: where they are, in a grid, their step, and their queries. */
@:noCompletion
@:access(helix.gyre)
@:allow(helix.gyre)
class Colliders2d {
	// Every collider created and not disposed, in their order; one disposed is dropped at the end of a step.
	static final live:Array<Collider2d> = [];
	// Whether the colliders' places were read since the scene's code ran last, and a collider was created.
	static var synced = false;
	// What else is solid, installed by the first solid tile layer. Without an initial value, as Application's hooks.
	static var source:Null<SolidSource2d>;
	// The count of steps executed.
	static var stepIndex = 0;
	// The layers stepped, each once.
	static final stepped:Array<Colliders2d> = [];
	// The touches that began or ended in the step: the two colliders and whether it began, and their count.
	static final firsts:Array<Null<Collider2d>> = [];
	static final seconds:Array<Null<Collider2d>> = [];
	static final begins:Array<Bool> = [];
	static var eventCount = 0;
	// A collider's world matrix, its parent's, and that one's inverse.
	static final matrix = new Matrix3();
	static final parentWorld = new Matrix3();
	static final parentInverse = new Matrix3();
	// The colliders a query found, and those found around one pushed.
	static final found:Array<Collider2d> = [];
	static final others:Array<Collider2d> = [];

	// The layer.
	final layer:Layer2d;
	// Its colliders by their places.
	final grid = new ColliderGrid2d();
	// The step it was last found in.
	var listedAt = -1;

	function new(layer:Layer2d)
		this.layer = layer;

	// A layer's colliders.
	static function of(layer:Layer2d):Colliders2d {
		if (layer.colliders == null)
			layer.colliders = new Colliders2d(layer);
		return layer.colliders;
	}

	// Whether two colliders meet.
	static function meet(first:Collider2d, second:Collider2d):Bool
		return first.mask & second.group != 0 && second.mask & first.group != 0 && !first.disposed && !second.disposed && !first.isAbove(second)
			&& !second.isAbove(first);

	// Reads every collider's place.
	static function sync():Void {
		synced = true;
		for (collider in live)
			place(collider);
		if (source != null)
			source.place();
	}

	// Reads a collider's layer, and its place when a transform above it changed.
	static function place(collider:Collider2d):Void {
		if (collider.disposed || !collider.enabled) {
			leave(collider);
			return;
		}
		var node:Node2d = collider;
		var kept = collider.kept, count = 0, changed = false;
		while (true) {
			var transform = node.transform;
			var position = transform.position, scale = transform.scale;
			if (count + 5 > kept.length) {
				for (_ in 0...5)
					kept.push(Math.NaN);
			}
			if (kept[count] != position.x
				|| kept[count + 1] != position.y
				|| kept[count + 2] != transform.rotation
				|| kept[count + 3] != scale.x
				|| kept[count + 4] != scale.y) {
				changed = true;
				kept[count] = position.x;
				kept[count + 1] = position.y;
				kept[count + 2] = transform.rotation;
				kept[count + 3] = scale.x;
				kept[count + 4] = scale.y;
			}
			count += 5;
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
		var layer:Layer2d = cast node.rootOf;
		var colliders = of(layer);
		if (collider.colliders != colliders) {
			leave(collider);
			collider.colliders = colliders;
			changed = true;
		}
		if (collider.keptShape != collider.shape) {
			collider.keptShape = collider.shape;
			changed = true;
		}
		if (changed)
			shape(collider);
	}

	// A collider leaves its layer's.
	static function leave(collider:Collider2d):Void {
		if (collider.colliders == null)
			return;
		collider.colliders.grid.remove(collider);
		collider.colliders = null;
		collider.stepKnown = false;
		collider.moved = false;
	}

	// A collider's shape placed in the layer's units.
	static function shape(collider:Collider2d):Void {
		var world = collider.computeWorld(matrix);
		var a = collider.a = world.a,
			b = collider.b = world.b,
			c = collider.c = world.c,
			d = collider.d = world.d;
		var x = collider.tx = world.tx, y = collider.ty = world.ty;
		var placed = collider.worldShape;
		switch collider.shape {
			case Circle(radius):
				placed.placeCircle(x, y, radius * Math.sqrt(Math.max(a * a + b * b, c * c + d * d)));
			case Rectangle(width, height):
				if (!(width > 0 && height > 0))
					placed.valid = false;
				else if (collider.isBody)
					placed.placeRectangle(x, y, width / 2 * Math.sqrt(a * a + b * b), 0, 0, height / 2 * Math.sqrt(c * c + d * d));
				else
					placed.placeRectangle(x, y, a * width / 2, b * width / 2, c * height / 2, d * height / 2);
			case _:
				placed.valid = false;
		}
		list(collider);
	}

	// A collider listed in its layer's grid where it is now, when its shape is tested.
	static function list(collider:Collider2d):Void {
		var grid = collider.colliders.grid;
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
		var bodyCount = 0, crowd = false, parents = false, total = live.length;
		for (i in 0...total) {
			var collider = live[i];
			if (collider.colliders != this)
				continue;
			if (!collider.isBody) {
				follow(collider);
				continue;
			}
			var body:Body2d = cast collider;
			if (paused && body.effectiveProcessMode() != Always)
				continue;
			if (!WorldShape2d.finite(body.tx) || !WorldShape2d.finite(body.ty))
				continue;
			bodyCount++;
			body.ran = stepIndex;
			body.px = body.startX = body.tx;
			body.py = body.startY = body.ty;
			if (body.pushable)
				crowd = true;
			if (body.children.length > 0)
				parents = true;
		}
		if (bodyCount == 0)
			return;
		for (i in 0...total)
			if (runs(live[i])) {
				Motion2d.begin(cast live[i]);
				Motion2d.carry();
				Motion2d.end();
				moveTo(cast live[i]);
			}
		for (i in 0...total) {
			var collider = live[i];
			if (collider.colliders == this && collider.moved && collider.solid)
				pushBodies(collider);
		}
		for (i in 0...total)
			if (runs(live[i])) {
				Motion2d.begin(cast live[i]);
				Motion2d.bringOut();
				Motion2d.advance(seconds);
				Motion2d.end();
				moveTo(cast live[i]);
			}
		if (crowd) {
			push(total);
			for (i in 0...total)
				if (runs(live[i])) {
					var body:Body2d = cast live[i];
					if (body.px == body.crowdX && body.py == body.crowdY)
						continue;
					Motion2d.begin(body);
					Motion2d.spread();
					Motion2d.end();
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
	inline function runs(collider:Collider2d):Bool
		return collider.isBody && collider.colliders == this && (cast collider : Body2d).ran == stepIndex;

	// How a collider that isn't a body moved since the last step.
	static function follow(collider:Collider2d):Void {
		collider.moved = false;
		var a = collider.a,
			b = collider.b,
			c = collider.c,
			d = collider.d,
			tx = collider.tx,
			ty = collider.ty;
		var oldA = collider.stepA,
			oldB = collider.stepB,
			oldC = collider.stepC,
			oldD = collider.stepD;
		var oldTx = collider.stepTx, oldTy = collider.stepTy;
		var determinant = oldA * oldD - oldB * oldC;
		if (collider.stepKnown
			&& collider.worldShape.valid
			&& determinant != 0
			&& (a != oldA || b != oldB || c != oldC || d != oldD || tx != oldTx || ty != oldTy)) {
			collider.moved = true;
			collider.moveA = (a * oldD - c * oldB) / determinant;
			collider.moveB = (b * oldD - d * oldB) / determinant;
			collider.moveC = (c * oldA - a * oldC) / determinant;
			collider.moveD = (d * oldA - b * oldC) / determinant;
			if (a == oldA && b == oldB && c == oldC && d == oldD) {
				// Moved without a turn: exactly.
				collider.moveA = collider.moveD = 1;
				collider.moveB = collider.moveC = 0;
				collider.moveTx = tx - oldTx;
				collider.moveTy = ty - oldTy;
			} else {
				collider.moveTx = tx - collider.moveA * oldTx - collider.moveC * oldTy;
				collider.moveTy = ty - collider.moveB * oldTx - collider.moveD * oldTy;
			}
		}
		collider.stepA = a;
		collider.stepB = b;
		collider.stepC = c;
		collider.stepD = d;
		collider.stepTx = tx;
		collider.stepTy = ty;
		collider.stepKnown = true;
	}

	// The bodies that a moved solid reaches on its way are pushed out of its way.
	function pushBodies(collider:Collider2d):Void {
		var shape = collider.worldShape;
		// The box around the shape before its move, from its middle and half axes moved back by it.
		var wide = shape.ax, tall = shape.ay;
		var determinant = collider.moveA * collider.moveD - collider.moveB * collider.moveC;
		var x = shape.x - collider.moveTx, y = shape.y - collider.moveTy;
		var oldX = (collider.moveD * x - collider.moveC * y) / determinant,
			oldY = (collider.moveA * y - collider.moveB * x) / determinant;
		var before = (Math.abs(collider.moveD) + Math.abs(collider.moveC) + Math.abs(collider.moveA) + Math.abs(collider.moveB)) / Math.abs(determinant) * (wide
			+ tall);
		if (!WorldShape2d.finite(oldX) || !WorldShape2d.finite(oldY) || !WorldShape2d.finite(before))
			return;
		var plain = collider.moveA == 1 && collider.moveD == 1 && collider.moveB == 0 && collider.moveC == 0;
		var count = grid.find(Math.min(shape.x - wide, oldX - (plain ? wide : before)), Math.min(shape.y - tall, oldY - (plain ? tall : before)),
			Math.max(shape.x + wide, oldX + (plain ? wide : before)), Math.max(shape.y + tall, oldY + (plain ? tall : before)), others);
		for (i in 0...count) {
			var other = others[i];
			if (!runs(other) || !meet(collider, other))
				continue;
			Motion2d.begin(cast other);
			Motion2d.pushBy(collider);
			Motion2d.end();
			moveTo(cast other);
		}
	}

	// A body's shape moved to where the body is.
	static function moveTo(body:Body2d):Void {
		var shape = body.worldShape;
		if (shape.x == body.px && shape.y == body.py)
			return;
		shape.moveTo(body.px, body.py);
		list(body);
	}

	// The pairs of bodies that may push each other, and their count.
	static final pushers:Array<Null<Body2d>> = [];
	static final pushed:Array<Null<Body2d>> = [];
	static var pairCount = 0;
	// How many times the pairs are parted in a step: a crowd pressed together requires more than once.
	static inline final PARTINGS = 4;

	// Parts the bodies that overlap, when one is pushable: their places alone, as the walls between are met after.
	function push(total:Int):Void {
		pairCount = 0;
		for (i in 0...total)
			if (runs(live[i])) {
				var body:Body2d = cast live[i];
				body.crowdX = body.px;
				body.crowdY = body.py;
				var shape = body.worldShape;
				if (shape.valid)
					findPairs(body, shape);
			}
		for (_ in 0...PARTINGS)
			for (i in 0...pairCount)
				part(pushers[i], pushed[i]);
		for (i in 0...pairCount) {
			pushers[i].worldShape.moveTo(pushers[i].px, pushers[i].py);
			pushed[i].worldShape.moveTo(pushed[i].px, pushed[i].py);
			pushers[i] = pushed[i] = null;
		}
	}

	function findPairs(body:Body2d, shape:WorldShape2d):Void {
		// A little farther than it reaches, as the pairs move.
		var wide = shape.ax * 1.25, tall = shape.ay * 1.25;
		var count = grid.find(shape.x - wide, shape.y - tall, shape.x + wide, shape.y + tall, found);
		for (i in 0...count) {
			if (!found[i].isBody || found[i] == body)
				continue;
			var other:Body2d = cast found[i];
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

	// Parts two bodies, each by half, or the one that is pushable.
	static function part(first:Body2d, second:Body2d):Void {
		var shape = first.worldShape, other = second.worldShape;
		var moves = second.ran == stepIndex;
		if (!moves) {
			second.px = other.x;
			second.py = other.y;
		}
		other.moveTo(second.px, second.py);
		var dx = first.px - second.px, dy = first.py - second.py;
		var round = shape.radius > 0;
		var apart = other.separation(first.px, first.py, round ? 0 : shape.ax, round ? 0 : shape.ay, shape.radius);
		var nx = WorldShape2d.normalX, ny = WorldShape2d.normalY;
		if (apart > -Math.min(shape.ax, shape.ay) / 256)
			return;
		// The later body moves right or down of one that isn't on either side of it.
		var later = first.serial > second.serial ? 1 : -1;
		if (first.gravity != 0 || second.gravity != 0) {
			ny = 0;
			nx = dx > 0 ? 1 : dx < 0 ? -1 : later;
			apart = Math.abs(dx) - shape.ax - other.ax;
		} else if (dx == 0 && dy == 0) {
			// In one place: a way of their own.
			var angle = (first.serial + second.serial) * 2.399963;
			nx = Trig.cos(angle) * later;
			ny = Trig.sin(angle) * later;
		} else if (nx * dx + ny * dy == 0) {
			nx = Math.abs(nx) * later;
			ny = Math.abs(ny) * later;
		}
		var share = first.pushable ? (second.pushable && moves ? .5 : 1) : 0;
		first.px -= nx * apart * share;
		first.py -= ny * apart * share;
		if (second.pushable && moves) {
			second.px += nx * apart * (1 - share);
			second.py += ny * apart * (1 - share);
		}
	}

	// A body's transform set to where it moved.
	static function write(body:Body2d):Void {
		if (body.px == body.startX && body.py == body.startY)
			return;
		var position = body.transform.position;
		var parent = body.parent;
		var world = parent.computeWorld(parentWorld);
		if (world.a == 1 && world.b == 0 && world.c == 0 && world.d == 1)
			position.set(body.px - world.tx, body.py - world.ty);
		else if (world.invert(parentInverse) != null)
			parentInverse.transformPoint(body.px, body.py, position);
	}

	// The colliders a body touches.
	function findTouches(body:Body2d):Void {
		var shape = body.worldShape;
		if (!shape.valid)
			return;
		var path = body.path, pathCount = body.pathCount;
		var left = body.px, right = body.px, top = body.py, bottom = body.py;
		for (i in 0...pathCount) {
			var x = path[i * 2], y = path[i * 2 + 1];
			if (x < left)
				left = x;
			if (x > right)
				right = x;
			if (y < top)
				top = y;
			if (y > bottom)
				bottom = y;
		}
		// A body that moved less than half its size can't pass through another unseen.
		var size = Math.min(shape.ax, shape.ay);
		var fast = right - left > size || bottom - top > size;
		var count = grid.find(left - shape.ax - size, top - shape.ay - size, right + shape.ax + size, bottom + shape.ay + size, found);
		var skin = Math.min(size / 64, 1 / 32);
		var hx = shape.radius > 0 ? 0 : shape.ax,
			hy = shape.radius > 0 ? 0 : shape.ay;
		for (i in 0...count) {
			var other = found[i];
			if (other == body || !meet(body, other))
				continue;
			var otherShape = other.worldShape;
			// A solid is touched beside it, and what is passed through by an overlap.
			var within = other.solid && !other.isBody ? skin / 2 : -skin / 8;
			if (otherShape.separation(body.px, body.py, hx, hy, shape.radius) < within) {
				touch(body, other);
				continue;
			}
			if (!fast || (other.solid && !other.isBody))
				continue;
			WorldShape2d.tolerance = 0;
			for (k in 1...pathCount) {
				var x = path[k * 2 - 2], y = path[k * 2 - 1];
				if (otherShape.sweep(x, y, hx, hy, shape.radius, path[k * 2] - x, path[k * 2 + 1] - y) && WorldShape2d.hitAt < 1) {
					touch(body, other);
					break;
				}
			}
		}
	}

	// A body touches another collider in this step.
	static function touch(body:Body2d, other:Collider2d):Void {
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

	static function addEvent(first:Collider2d, second:Collider2d, began:Bool):Void {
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
				var body:Body2d = cast collider;
				var touched = body.touched, remaining = 0;
				for (k in 0...touched.length) {
					var partner = touched[k];
					var ended = body.touchedAt[k] != stepIndex
						&& (body.colliders == null
							|| partner.colliders == null
							|| body.ran == stepIndex
							|| (partner.isBody && (cast partner : Body2d).ran == stepIndex));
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
	static function isPresent(collider:Collider2d):Bool {
		if (collider.disposed || !collider.enabled)
			return false;
		var node:Node2d = collider;
		while (node.parent != null)
			node = node.parent;
		return node.rootOf != null;
	}

	static function forget(body:Body2d, partner:Collider2d):Void {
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

	// The colliders a circle reaches (Layer2d.findColliders).
	function findAll(x:Float, y:Float, radius:Float, mask:Int, out:Null<Array<Collider2d>>):Array<Collider2d> {
		refresh();
		if (out == null)
			out = [];
		var kept = 0;
		if (WorldShape2d.finite(x) && WorldShape2d.finite(y) && radius >= 0) {
			var count = grid.find(x - radius, y - radius, x + radius, y + radius, found);
			for (i in 0...count) {
				var collider = found[i];
				if (collider.group & mask == 0 || collider.disposed || !collider.enabled)
					continue;
				if (collider.worldShape.separation(x, y, 0, 0, radius) > 0)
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

	// The first solid a ray meets (Layer2d.castRay).
	function meetRay(x:Float, y:Float, toX:Float, toY:Float, mask:Int, out:Null<ColliderHit2d>):Null<ColliderHit2d> {
		refresh();
		var dx = toX - x, dy = toY - y;
		var length = Math.sqrt(dx * dx + dy * dy);
		if (!(length > 0) || !WorldShape2d.finite(length) || !WorldShape2d.finite(x) || !WorldShape2d.finite(y))
			return null;
		WorldShape2d.tolerance = 0;
		rayAt = Math.POSITIVE_INFINITY;
		rayShape = null;
		var count = grid.find(Math.min(x, toX), Math.min(y, toY), Math.max(x, toX), Math.max(y, toY), found);
		for (i in 0...count) {
			var collider = found[i];
			if (!collider.solid || collider.group & mask == 0 || collider.disposed || !collider.enabled)
				continue;
			var shape = collider.worldShape;
			shape.oneWay = collider.oneWay && !collider.isBody;
			shape.owner = collider;
			testRay(shape, x, y, dx, dy);
		}
		if (source != null && mask & 1 != 0 && source.clip(layer, x, y, dx, dy)) {
			// The ray in pieces, so few tiles are read around each.
			var at = source.clipStart, end = source.clipEnd;
			var piece = 16 * source.smallest / length;
			while (at < end && at < rayAt) {
				var next = at + piece;
				if (!(next > at) || next > end)
					next = end;
				Motion2d.shapeCount = 0;
				var x0 = x + dx * at,
					y0 = y + dy * at,
					x1 = x + dx * next,
					y1 = y + dy * next;
				source.gather(layer, Math.min(x0, x1), Math.min(y0, y1), Math.max(x0, x1), Math.max(y0, y1));
				for (i in 0...Motion2d.shapeCount)
					testRay(Motion2d.shapes[i], x, y, dx, dy);
				at = next;
			}
		}
		if (rayShape == null)
			return null;
		if (out == null)
			out = new ColliderHit2d();
		out.collider = rayShape.owner;
		out.tileLayer = rayShape.tileLayer;
		out.column = rayShape.column;
		out.row = rayShape.row;
		out.x = x + dx * rayAt;
		out.y = y + dy * rayAt;
		out.normalX = rayX;
		out.normalY = rayY;
		out.distance = length * rayAt;
		return out;
	}

	// The first shape a ray has met, when and its normal.
	static var rayShape:Null<WorldShape2d> = null;
	static var rayAt = 0.;
	static var rayX = 0.;
	static var rayY = 0.;

	static function testRay(shape:WorldShape2d, x:Float, y:Float, dx:Float, dy:Float):Void {
		if (!shape.sweep(x, y, 0, 0, 0, dx, dy))
			return;
		var at = WorldShape2d.hitAt;
		if (at > 1 || at >= rayAt || (shape.oneWay && WorldShape2d.normalY > -Motion2d.GROUND))
			return;
		rayAt = at;
		rayShape = shape;
		rayX = WorldShape2d.normalX;
		rayY = WorldShape2d.normalY;
	}
}
