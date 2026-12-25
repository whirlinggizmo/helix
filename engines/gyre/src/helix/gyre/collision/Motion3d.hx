package helix.gyre.collision;

/** A body's motion in a step: against the solids around it, gathered once for a step's move, the body tested as a point against the
	solids widened by it (`WorldShape3d`).

	The body's shape is tested `skin` smaller on every side than it is, and a move stops `skin` before a surface. So the body rests
	exactly against the surface, the rounding of its place never places it inside, and it slides along a floor of many pieces without
	meeting the side of the next one. */
@:noCompletion
@:access(helix.gyre)
@:allow(helix.gyre)
class Motion3d {
	// How far up a normal points, at least, for a one-way collider to stop a body, and how far down for a surface to be a ceiling: a
	// little less than at 45 degrees.
	static inline final GROUND = .7;
	// How far across a wall's normal points along x or z, at least, for it to block the body on that side.
	static inline final ACROSS = .1;
	// The most surfaces a move meets in a step, and the most pieces a long move is tested in.
	static inline final MOST_HITS = 8;
	static inline final MOST_PIECES = 4096;
	// The most corners of a way recorded.
	static inline final MOST_CORNERS = 10;
	// The most tries at a climb, each further across than the last, before one at the body's radius across.
	static inline final MOST_CLIMBS = 4;
	// The steps in which a body that stays clear of the solids is checked once.
	static inline final CHECKS = 8;

	// The body, its layer's colliders, its middle, and its shape skin smaller: a box's half sizes, a capsule's half segment and radius, or
	// a sphere's radius.
	static var body:Null<Body3d>;
	static var world:Null<Colliders3d>;
	static var px = 0.;
	static var py = 0.;
	static var pz = 0.;
	static var hx = 0.;
	static var hy = 0.;
	static var hz = 0.;
	static var hs = 0.;
	static var r = 0.;
	static var skin = 0.;
	// The least a body is moved by a correction.
	static var slack = 0.;
	// Whether the body's shape is tested.
	static var shaped = false;
	// How far up a normal points at least, its y, for the surface to be the body's ground (Body3d.maxSlope).
	static var groundLimit = 0.;

	// The shapes gathered, the body's, and the box they were gathered in.
	static var shapes:Array<WorldShape3d> = [];
	// Each gathered shape's box, six numbers by its index: its middle's x, y and z and its half sizes. One array's numbers are read faster
	// than as many shapes' fields.
	static var bounds:Array<Float> = [];
	static var shapeCount = 0;
	static var gathered = false;
	static var gatheredLeft = 0.;
	static var gatheredBottom = 0.;
	static var gatheredBack = 0.;
	static var gatheredRight = 0.;
	static var gatheredTop = 0.;
	static var gatheredFront = 0.;
	static final found:Array<Collider3d> = [];
	// The collider not tested now, or null.
	static var ignored:Null<Collider3d> = null;

	// The last sweep's hit: the shape and the normal; and the first ground it met, and when.
	static var hit:Null<WorldShape3d> = null;
	static var hitX = 0.;
	static var hitY = 0.;
	static var hitZ = 0.;
	static var ground:Null<WorldShape3d> = null;
	static var groundX = 0.;
	static var groundY = 0.;
	static var groundZ = 0.;
	static var groundAt = 0.;

	// A body's shape's half sizes, half segment, as the motion reads them.
	static inline function halfX(shape:WorldShape3d):Float
		return shape.kind == WorldShape3d.BOX ? Math.abs(shape.ux) : 0;

	static inline function halfY(shape:WorldShape3d):Float
		return shape.kind == WorldShape3d.BOX ? Math.abs(shape.vy) : 0;

	static inline function halfZ(shape:WorldShape3d):Float
		return shape.kind == WorldShape3d.BOX ? Math.abs(shape.wz) : 0;

	static inline function halfSegment(shape:WorldShape3d):Float
		return shape.kind == WorldShape3d.CAPSULE ? Math.abs(shape.sy) : 0;

	// The count of bodies read to be moved, by which a shape is known as one this body couldn't be moved out of (WorldShape3d.stuckIn).
	static var turn = 0;

	// A body read, to be moved.
	static function begin(moving:Body3d):Void {
		body = moving;
		world = moving.colliders;
		px = moving.px;
		py = moving.py;
		pz = moving.pz;
		// The shapes the body gathered last, while the solids and what it meets are the same.
		shapes = moving.gatheredShapes;
		bounds = moving.gatheredBounds;
		gathered = moving.gatheredAt == world.solidsAt && moving.gatheredGroup == moving.group && moving.gatheredMask == moving.mask;
		shapeCount = gathered ? moving.gatheredCount : 0;
		if (!gathered)
			moving.ground = null;
		turn++;
		gatheredLeft = moving.gatheredLeft;
		gatheredBottom = moving.gatheredBottom;
		gatheredBack = moving.gatheredBack;
		gatheredRight = moving.gatheredRight;
		gatheredTop = moving.gatheredTop;
		gatheredFront = moving.gatheredFront;
		ignored = null;
		groundLimit = moving.groundY;
		var shape = moving.worldShape;
		shaped = shape.valid;
		var least = Math.min(shape.ax, Math.min(shape.ay, shape.az)) / 64;
		skin = least < 1 / 32 ? least : 1 / 32;
		slack = skin / 8;
		if (shape.kind == WorldShape3d.BOX) {
			hx = halfX(shape) - skin;
			hy = halfY(shape) - skin;
			hz = halfZ(shape) - skin;
			hs = r = 0;
		} else {
			hx = hy = hz = 0;
			hs = halfSegment(shape);
			r = shape.radius - skin;
		}
	}

	// The body's place written, and the shapes it gathered retained for the step.
	static function end():Void {
		body.px = px;
		body.py = py;
		body.pz = pz;
		if (gathered) {
			body.gatheredAt = world.solidsAt;
			body.gatheredGroup = body.group;
			body.gatheredMask = body.mask;
			body.gatheredCount = shapeCount;
			body.gatheredLeft = gatheredLeft;
			body.gatheredBottom = gatheredBottom;
			body.gatheredBack = gatheredBack;
			body.gatheredRight = gatheredRight;
			body.gatheredTop = gatheredTop;
			body.gatheredFront = gatheredFront;
		}
		body = null;
	}

	// How far the body reaches below its middle, as tested.
	static inline function below():Float
		return hy + hs + r;

	// The shapes around the body gathered, for a move by dx, dy, dz: not again while the last gathered are enough.
	static function cover(dx:Float, dy:Float, dz:Float):Void {
		var wide = hx + r + 4 * skin,
			tall = hy + hs + r + 4 * skin,
			deep = hz + r + 4 * skin;
		var left = px - wide,
			right = px + wide,
			bottom = py - tall,
			top = py + tall,
			back = pz - deep,
			front = pz + deep;
		if (dx < 0)
			left += dx;
		else
			right += dx;
		if (dy < 0)
			bottom += dy;
		else
			top += dy;
		if (dz < 0)
			back += dz;
		else
			front += dz;
		if (gathered && left >= gatheredLeft && right <= gatheredRight && bottom >= gatheredBottom && top <= gatheredTop && back >= gatheredBack
			&& front <= gatheredFront)
			return;
		gathered = true;
		var margin = Math.max(wide, Math.max(tall, deep)) * .25;
		gatheredLeft = left - margin;
		gatheredBottom = bottom - margin;
		gatheredBack = back - margin;
		gatheredRight = right + margin;
		gatheredTop = top + margin;
		gatheredFront = front + margin;
		gather(gatheredLeft, gatheredBottom, gatheredBack, gatheredRight, gatheredTop, gatheredFront);
	}

	static function gather(left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float):Void {
		shapeCount = 0;
		var count = world.grid.find(left, bottom, back, right, top, front, found);
		for (i in 0...count) {
			var collider = found[i];
			if (!collider.isTrigger && !collider.isBody && Colliders3d.meet(body, collider)) {
				var shape = collider.worldShape;
				if (shape.kind == WorldShape3d.MESH) {
					shapeCount = collider.keptShape.gather(collider, left, bottom, back, right, top, front, shapes, shapeCount);
					continue;
				}
				shape.oneWay = collider.oneWay;
				shape.owner = collider;
				add(shape);
			}
		}
		if (bounds.length < shapeCount * 6)
			bounds.resize(shapeCount * 6);
		for (i in 0...shapeCount) {
			var shape = shapes[i], b = i * 6;
			bounds[b] = shape.x;
			bounds[b + 1] = shape.y;
			bounds[b + 2] = shape.z;
			bounds[b + 3] = shape.ax;
			bounds[b + 4] = shape.ay;
			bounds[b + 5] = shape.az;
		}
	}

	// How far a gathered shape's box is from a box, squared: its middle and half sizes. A body's core widened by its radius doesn't reach a
	// shape further than the radius from the core's box.
	static inline function apart(bounds:Array<Float>, i:Int, mx:Float, my:Float, mz:Float, ex:Float, ey:Float, ez:Float):Float {
		var b = i * 6;
		var gx = Math.abs(bounds[b] - mx) - bounds[b + 3] - ex,
			gz = Math.abs(bounds[b + 2] - mz) - bounds[b + 5] - ez,
			gy = Math.abs(bounds[b + 1] - my) - bounds[b + 4] - ey;
		if (gx < 0)
			gx = 0;
		if (gy < 0)
			gy = 0;
		if (gz < 0)
			gz = 0;
		return gx * gx + gy * gy + gz * gz;
	}

	// A shape added to those gathered.
	static function add(shape:WorldShape3d):Void {
		if (shapeCount < shapes.length)
			shapes[shapeCount] = shape;
		else
			shapes.push(shape);
		shapeCount++;
	}

	// The part of a move by dx, dy, dz that the body completes before it is stopped, 0 to 1, against the shapes gathered: writes the hit,
	// and, when it is sought, the first ground met, which may be after the hit.
	static function sweep(dx:Float, dy:Float, dz:Float, seeksGround = false):Float {
		hit = ground = null;
		groundAt = Math.POSITIVE_INFINITY;
		var groundIndex = -1;
		var length = Math.sqrt(dx * dx + dy * dy + dz * dz);
		var first = 1 + 8 * skin / length, part = 1.;
		WorldShape3d.tolerance = skin;
		// The box the body's core sweeps: a shape whose box is further from it than the body's radius and the skin isn't met, and isn't
		// tested. Once a shape is met, the way until then alone counts.
		var round = (r + skin * 1.001) * (r + skin * 1.001);
		var mx = px + dx / 2, my = py + dy / 2, mz = pz + dz / 2;
		var ex = hx + Math.abs(dx) / 2,
			ey = hy + hs + Math.abs(dy) / 2,
			ez = hz + Math.abs(dz) / 2;
		var shapes = shapes, bounds = bounds;
		// Met later than both the first and the first ground, a shape doesn't change them.
		WorldShape3d.before = Math.POSITIVE_INFINITY;
		for (i in 0...shapeCount) {
			if (apart(bounds, i, mx, my, mz, ex, ey, ez) > round)
				continue;
			var shape = shapes[i];
			if (ignored != null && shape.owner == ignored)
				continue;
			if (!shape.sweep(px, py, pz, hx, hy, hz, hs, r, dx, dy, dz))
				continue;
			var at = WorldShape3d.hitAt,
				nx = WorldShape3d.normalX,
				ny = WorldShape3d.normalY,
				nz = WorldShape3d.normalZ;
			if (shape.oneWay && ny < GROUND)
				continue;
			var against = -(dx * nx + dy * ny + dz * nz);
			if (!(against > 0))
				continue;
			var stop = at - skin / against;
			if (!(stop < 1))
				continue;
			if (stop < 0)
				stop = 0;
			if (ny >= groundLimit && at < groundAt) {
				ground = shape;
				groundIndex = i;
				groundX = nx;
				groundY = ny;
				groundZ = nz;
				groundAt = at;
			}
			if (at < first) {
				first = at;
				part = stop;
				hit = shape;
				hitX = nx;
				hitY = ny;
				hitZ = nz;
			}
			var before = seeksGround && groundAt > first ? groundAt : first;
			if (before < WorldShape3d.before) {
				WorldShape3d.before = before;
				if (before < 1) {
					mx = px + dx * before / 2;
					my = py + dy * before / 2;
					mz = pz + dz * before / 2;
					ex = hx + Math.abs(dx) * before / 2;
					ey = hy + hs + Math.abs(dy) * before / 2;
					ez = hz + Math.abs(dz) * before / 2;
				}
			}
		}
		WorldShape3d.before = Math.POSITIVE_INFINITY;
		// The ground is tested first the next time, as what is met later than it isn't tested through.
		if (groundIndex > 0) {
			var met = shapes[groundIndex];
			shapes[groundIndex] = shapes[0];
			shapes[0] = met;
			for (k in 0...6) {
				var number = bounds[groundIndex * 6 + k];
				bounds[groundIndex * 6 + k] = bounds[k];
				bounds[k] = number;
			}
		}
		return part;
	}

	// How long a move is tested at once, so few shapes are gathered for each part.
	static function pieceLength():Float {
		var length = 4 * world.grid.cellSize;
		if (length == 0)
			length = Math.POSITIVE_INFINITY;
		var size = 2 * Math.max(hx, Math.max(hy + hs, hz)) + 2 * r;
		return length > size ? length : size;
	}

	// Moves the body by dx, dy, dz, sliding along what it meets, its velocity unchanged.
	static function shove(dx:Float, dy:Float, dz:Float):Void {
		if (!shaped) {
			px += dx;
			py += dy;
			pz += dz;
			return;
		}
		var most = pieceLength();
		var hits = 0, pieces = 0;
		while (hits < 4 && pieces < MOST_PIECES) {
			var length = Math.sqrt(dx * dx + dy * dy + dz * dz);
			if (!(length > slack * 1e-3))
				return;
			var piece = length > most ? most / length : 1;
			cover(dx * piece, dy * piece, dz * piece);
			var part = sweep(dx * piece, dy * piece, dz * piece) * piece;
			px += dx * part;
			py += dy * part;
			pz += dz * part;
			if (hit == null && piece == 1)
				return;
			dx *= 1 - part;
			dy *= 1 - part;
			dz *= 1 - part;
			if (hit == null) {
				pieces++;
				continue;
			}
			hits++;
			if (hitY < groundLimit)
				body.wasClear = false;
			var against = dx * hitX + dy * hitY + dz * hitZ;
			dx -= hitX * against;
			dy -= hitY * against;
			dz -= hitZ * against;
		}
	}

	// Whether the body is where its last step left it, outside every solid, and the solids are the same: its moves stop before each. A
	// move over an edge may leave it inside by less than the skin, so it is checked every CHECKS steps still.
	static function isClear():Bool {
		var shape = body.worldShape;
		return body.wasClear
			&& (Colliders3d.stepIndex + body.serial) % CHECKS != 0 && body.clearAt == world.solidsAt && px == body.clearX && py == body.clearY
				&& pz == body.clearZ && shape.ax == body.clearWide && shape.ay == body.clearTall && shape.az == body.clearDeep
				&& body.gatheredGroup == body.group && body.gatheredMask == body.mask;
	}

	// Moves the body out of the solids it is inside, the deepest first, each time the shortest way and at most to another solid.
	static function bringOut():Void {
		if (!shaped || isClear())
			return;
		cover(0, 0, 0);
		body.wasClear = true;
		body.checkedAt = Colliders3d.stepIndex;
		for (_ in 0...8) {
			var deepest = slack, worst:Null<WorldShape3d> = null, outX = 0., outY = 0., outZ = 0.;
			// A shape apart from the body by the skin or more isn't one it is inside.
			var round = (r + skin) * (r + skin);
			for (i in 0...shapeCount) {
				if (apart(bounds, i, px, py, pz, hx, hy + hs, hz) > round)
					continue;
				var shape = shapes[i];
				if (shape.oneWay || shape.stuckIn == turn)
					continue;
				WorldShape3d.enough = skin - deepest;
				var apart = shape.separation(px, py, pz, hx, hy, hz, hs, r);
				if (skin - apart > deepest) {
					deepest = skin - apart;
					worst = shape;
					outX = WorldShape3d.normalX;
					outY = WorldShape3d.normalY;
					outZ = WorldShape3d.normalZ;
				}
			}
			WorldShape3d.enough = Math.POSITIVE_INFINITY;
			if (worst == null)
				return;
			body.wasClear = false;
			cover(outX * deepest, outY * deepest, outZ * deepest);
			var part = sweep(outX * deepest, outY * deepest, outZ * deepest);
			px += outX * deepest * part;
			py += outY * deepest * part;
			pz += outZ * deepest * part;
			if (deepest * part < slack)
				worst.stuckIn = turn;
		}
	}

	// Moves the body with the collider it stands on, when that moved in this step: the place under the body's middle moved with it.
	static function carry():Void {
		var floor = body.floor;
		if (floor == null || !floor.move.moved || floor.isTrigger || floor.colliders != world || !Colliders3d.meet(body, floor))
			return;
		var move = floor.move;
		var y = py - below();
		ignored = floor;
		shove(move.moveX(px, y, pz) - px, move.moveY(px, y, pz) - y, move.moveZ(px, y, pz) - pz);
		ignored = null;
	}

	// Pushes the body by a solid collider that moved in this step, when it moved into it: the body's way against the collider where it is
	// now, from where the body would be had it moved along. One that the body stands on has moved it along.
	static function pushBy(collider:Collider3d):Void {
		if (!shaped || collider == body.floor)
			return;
		var move = collider.move;
		var fromX = move.moveX(px, py, pz),
			fromY = move.moveY(px, py, pz),
			fromZ = move.moveZ(px, py, pz);
		var dx = px - fromX, dy = py - fromY, dz = pz - fromZ;
		WorldShape3d.tolerance = skin;
		// The shapes around the body's way: its shape, or a mesh's triangles; the first met.
		var wide = hx + r + 4 * skin,
			tall = hy + hs + r + 4 * skin,
			deep = hz + r + 4 * skin;
		var count = Colliders3d.shapesOf(collider, Math.min(fromX, px)
			- wide, Math.min(fromY, py)
			- tall, Math.min(fromZ, pz)
			- deep,
			Math.max(fromX, px)
			+ wide, Math.max(fromY, py)
			+ tall, Math.max(fromZ, pz)
			+ deep);
		var first = Math.POSITIVE_INFINITY, nx = 0., ny = 0., nz = 0.;
		for (k in 0...count) {
			if (!Colliders3d.near[k].sweep(fromX, fromY, fromZ, hx, hy, hz, hs, r, dx, dy, dz))
				continue;
			if (collider.oneWay && WorldShape3d.normalY < GROUND)
				continue;
			if (WorldShape3d.hitAt < first && dx * WorldShape3d.normalX + dy * WorldShape3d.normalY + dz * WorldShape3d.normalZ < 0) {
				first = WorldShape3d.hitAt;
				nx = WorldShape3d.normalX;
				ny = WorldShape3d.normalY;
				nz = WorldShape3d.normalZ;
			}
		}
		if (first < Math.POSITIVE_INFINITY)
			pushOut(dx, dy, dz, first, nx, ny, nz, collider);
	}

	// Moves the body out of a solid that moved into it, met at a part of the way it moved by dx, dy, dz toward the body, along the
	// surface's normal: the rest of the way is along the surface. The two touch.
	static function pushOut(dx:Float, dy:Float, dz:Float, at:Float, nx:Float, ny:Float, nz:Float, collider:Collider3d):Void {
		var against = -(dx * nx + dy * ny + dz * nz);
		if (!(against > 0))
			return;
		var stop = at - skin / against;
		if (!(stop < 1))
			return;
		if (stop < 0)
			stop = 0;
		var out = against * (1 - stop);
		ignored = collider;
		shove(nx * out, ny * out, nz * out);
		ignored = null;
		// A solid that moved into the body touches it, though the push may leave them apart by its turn.
		Colliders3d.touch(body, collider);
	}

	// Moves the body by its velocity for a step.
	static function advance(seconds:Float):Void {
		var velocity = body.velocity;
		var gravity = body.gravity;
		var falls = gravity > 0;
		var walking = falls && body.grounded && !body.wedged && velocity.y <= 0;
		// A jump, the velocity set up, as the step begins.
		var jumped = velocity.y > 0;
		body.wedged = false;
		velocity.y -= gravity * seconds;
		if (velocity.y < -body.maxFallSpeed)
			velocity.y = -body.maxFallSpeed;
		if (!WorldShape3d.finite(velocity.x) || !WorldShape3d.finite(velocity.y) || !WorldShape3d.finite(velocity.z))
			velocity.set(0, 0, 0);
		body.grounded = false;
		body.blockedX = body.blockedY = body.blockedZ = 0;
		body.floor = null;
		body.pathCount = 0;
		corner();
		if (!shaped) {
			px += velocity.x * seconds;
			py += velocity.y * seconds;
			pz += velocity.z * seconds;
		} else if (slide(seconds, falls, walking))
			land();
		corner();
		if (body.grounded) {
			body.blockedY = -1;
			body.airSeconds = 0;
		} else if (jumped || velocity.y > 0)
			body.airSeconds = Math.POSITIVE_INFINITY;
		else
			body.airSeconds += seconds;
	}

	// The length of the way walked in the step.
	static var walked = 0.;

	// The move along the ground, written by alongGround.
	static var moveX = 0.;
	static var moveY = 0.;
	static var moveZ = 0.;

	// A move across, dx and dz, laid along the ground of a normal, of the length provided: its direction across retained.
	static function alongGround(dx:Float, dz:Float, length:Float, nx:Float, ny:Float, nz:Float):Void {
		var dy = ny > 0 ? -(nx * dx + nz * dz) / ny : 0;
		var laid = Math.sqrt(dx * dx + dy * dy + dz * dz);
		if (!(laid > 0)) {
			moveX = moveY = moveZ = 0;
			return;
		}
		var scale = length / laid;
		moveX = dx * scale;
		moveY = dy * scale;
		moveZ = dz * scale;
	}

	// The sides of the walls met, written from a normal.
	static function blockAcross(nx:Float, nz:Float):Void {
		var across = Math.sqrt(nx * nx + nz * nz);
		if (!(across > 0))
			return;
		if (nx / across < -ACROSS)
			body.blockedX = 1;
		else if (nx / across > ACROSS)
			body.blockedX = -1;
		if (nz / across < -ACROSS)
			body.blockedZ = 1;
		else if (nz / across > ACROSS)
			body.blockedZ = -1;
	}

	// The body's move in a step, its velocity cut by what it meets. Returns whether it walks at the end: it did before, or landed.
	static function slide(seconds:Float, falls:Bool, walking:Bool):Bool {
		var velocity = body.velocity;
		var dx = velocity.x * seconds,
			dy = velocity.y * seconds,
			dz = velocity.z * seconds;
		walked = 0;
		if (walking) {
			// Along the ground, at the speed across.
			alongGround(dx, dz, Math.sqrt(dx * dx + dz * dz), body.floorX, body.floorY, body.floorZ);
			dx = moveX;
			dy = moveY;
			dz = moveZ;
		}
		var most = pieceLength();
		var hits = 0, pieces = 0;
		// The way across that the first steep slope met faces, to detect a second facing the other way.
		var steepX = 0., steepZ = 0., wedgedBoth = false;
		while (hits < MOST_HITS && pieces < MOST_PIECES) {
			var length = Math.sqrt(dx * dx + dy * dy + dz * dz);
			if (!(length > slack * 1e-3))
				break;
			var piece = length > most ? most / length : 1;
			cover(dx * piece, dy * piece, dz * piece);
			var part = sweep(dx * piece, dy * piece, dz * piece) * piece;
			px += dx * part;
			py += dy * part;
			pz += dz * part;
			if (walking)
				walked += length * part;
			if (hit == null && piece == 1)
				break;
			dx *= 1 - part;
			dy *= 1 - part;
			dz *= 1 - part;
			if (hit == null) {
				pieces++;
				continue;
			}
			hits++;
			corner();
			if (hit.owner != null)
				Colliders3d.touch(body, hit.owner);
			var nx = hitX, ny = hitY, nz = hitZ;
			var isGround = ny >= groundLimit;
			if (!isGround)
				body.wasClear = false;
			if (isGround && falls && (walking || velocity.y <= 0)) {
				// Landed, or walked onto another slope: the rest of the way is along it, at the length across when it landed.
				var acrossX = dx, acrossZ = dz;
				var rest = walking ? Math.sqrt(dx * dx + dy * dy + dz * dz) : Math.sqrt(dx * dx + dz * dz);
				walking = true;
				velocity.y = 0;
				alongGround(acrossX, acrossZ, rest, nx, ny, nz);
				dx = moveX;
				dy = moveY;
				dz = moveZ;
				body.floorX = nx;
				body.floorY = ny;
				body.floorZ = nz;
				continue;
			}
			if (walking) {
				if (ny < 0) {
					// A ceiling over a slope ends the walk.
					blockAcross(nx, nz);
					velocity.x = velocity.z = 0;
					break;
				}
				if (body.stepHeight > 0 && climb(dx, dz)) {
					dx = moveX;
					dy = moveY;
					dz = moveZ;
					continue;
				}
				// A wall: the walk continues along it.
				blockAcross(nx, nz);
				var across = Math.sqrt(nx * nx + nz * nz);
				if (!(across > 0))
					break;
				var wx = nx / across, wz = nz / across;
				var into = velocity.x * wx + velocity.z * wz;
				if (into < 0) {
					velocity.x -= wx * into;
					velocity.z -= wz * into;
				}
				into = dx * wx + dz * wz;
				var restX = dx, restZ = dz;
				if (into < 0) {
					restX -= wx * into;
					restZ -= wz * into;
				}
				alongGround(restX, restZ, Math.sqrt(restX * restX + restZ * restZ), body.floorX, body.floorY, body.floorZ);
				dx = moveX;
				dy = moveY;
				dz = moveZ;
				continue;
			}
			if (isGround) {
				if (!falls) {
					body.grounded = true;
					body.floor = hit.owner;
					body.floorX = nx;
					body.floorY = ny;
					body.floorZ = nz;
				}
				body.blockedY = -1;
			} else if (ny <= -GROUND)
				body.blockedY = 1;
			else
				blockAcross(nx, nz);
			var steep = falls && ny > 0 && !isGround;
			var across = Math.sqrt(nx * nx + nz * nz);
			var against = velocity.x * nx + velocity.y * ny + velocity.z * nz;
			if (against < 0) {
				var upBefore = velocity.y > 0 ? velocity.y : 0;
				var vy = velocity.y - ny * against;
				if (steep && vy > upBefore && across > 0) {
					// A steep slope doesn't raise a body that moves into it: only the way across into it is removed.
					var wx = nx / across, wz = nz / across;
					var into = velocity.x * wx + velocity.z * wz;
					if (into < 0) {
						velocity.x -= wx * into;
						velocity.z -= wz * into;
					}
				} else {
					velocity.x -= nx * against;
					velocity.y = vy;
					velocity.z -= nz * against;
				}
			}
			against = dx * nx + dy * ny + dz * nz;
			if (against < 0) {
				var upBefore = dy > 0 ? dy : 0;
				var my = dy - ny * against;
				if (steep && my > upBefore && across > 0) {
					var wx = nx / across, wz = nz / across;
					var into = dx * wx + dz * wz;
					if (into < 0) {
						dx -= wx * into;
						dz -= wz * into;
					}
				} else {
					dx -= nx * against;
					dy = my;
					dz -= nz * against;
				}
			}
			if (steep && across > 0) {
				var wx = nx / across, wz = nz / across;
				if (steepX == 0 && steepZ == 0) {
					steepX = wx;
					steepZ = wz;
				} else if (steepX * wx + steepZ * wz < 0)
					wedgedBoth = true;
			}
		}
		if (wedgedBoth && !walking) {
			// Between two steep slopes, the body rests on both.
			body.grounded = body.wedged = true;
			if (velocity.y < 0)
				velocity.y = 0;
		}
		return walking;
	}

	// Climbs a step of at most the body's stepHeight in a walk's way across, dx and dz: up, across, then down onto ground. False, the
	// body where it was, when there isn't such a step. A round bottom that descends onto the step's edge where it's too steep to stand
	// on is moved across further, as far as the edge's slope there requires, and at most its radius, so it climbs at the walk's speed.
	// On success, the rest of the way along the step's top is written to moveX, moveY, moveZ, and the floor.
	static function climb(dx:Float, dz:Float):Bool {
		var across = Math.sqrt(dx * dx + dz * dz);
		if (!(across > slack))
			return false;
		var reach = across;
		// The most a normal may lean across for the body to stand, a little less than maxSlope allows.
		var allowed = Math.sqrt(1 - groundLimit * groundLimit) * .9;
		for (_ in 0...MOST_CLIMBS) {
			if (climbAcross(dx, dz, across, reach))
				return true;
			if (!(reach < r) || hit == null)
				break;
			// Down on an edge too steep to stand: the edge is as far ahead of the body's middle as the normal leans, the body resting its
			// full radius from it.
			var lean = Math.sqrt(hitX * hitX + hitZ * hitZ);
			var toward = -(dx * hitX + dz * hitZ) / (across * lean);
			if (!(lean > allowed && toward > .1))
				break;
			var further = (r + skin) * (lean - allowed) / toward;
			reach = reach + further < r ? reach + further : r;
		}
		return reach < r && climbAcross(dx, dz, across, r);
	}

	// Climbs a step moved across by the walk's way, dx and dz of length across, lengthened to reach: false, the body where it was, when it
	// doesn't land on ground on top. The down move's hit is retained.
	static function climbAcross(dx:Float, dz:Float, across:Float, reach:Float):Bool {
		var fromX = px, fromY = py, fromZ = pz;
		var ux = dx * reach / across, uz = dz * reach / across;
		var height = body.stepHeight;
		cover(0, height, 0);
		var up = sweep(0, height, 0) * height;
		py += up;
		cover(ux, 0, uz);
		var part = sweep(ux, 0, uz);
		if (part * reach > slack) {
			px += ux * part;
			pz += uz * part;
			var down = up + 2 * skin;
			cover(0, -down, 0);
			var fall = sweep(0, -down, 0, true);
			if (ground != null && hit == ground && py - fall * down > fromY - 2 * skin) {
				py -= fall * down;
				walked += reach * part;
				body.floor = ground.owner;
				body.floorX = groundX;
				body.floorY = groundY;
				body.floorZ = groundZ;
				if (ground.owner != null)
					Colliders3d.touch(body, ground.owner);
				// The rest of the walk's way, less the way across the step.
				var rest = across - reach * part;
				if (rest > 0)
					alongGround(dx * rest / across, dz * rest / across, rest, groundX, groundY, groundZ);
				else
					moveX = moveY = moveZ = 0;
				return true;
			}
		}
		px = fromX;
		py = fromY;
		pz = fromZ;
		return false;
	}

	// Whether the body is still against the triangle's face it was last placed on, so the ground under it needn't be sought. What
	// rises above that face by less than the skin may be met later so: every CHECKS steps the ground is sought still.
	static function isOnGround():Bool {
		var on = body.ground;
		if (on == null || (Colliders3d.stepIndex + body.serial) % CHECKS == 0)
			return false;
		var nx = body.floorX, ny = body.floorY, nz = body.floorZ;
		if (ny < groundLimit)
			return false;
		var x = px - on.x, y = py - hs - on.y, z = pz - on.z;
		var away = x * nx + y * ny + z * nz - r - skin;
		if (away > slack || away < -slack)
			return false;
		// The ground met since may be another, of another normal.
		return on.covers(x - nx * (r + skin), y - ny * (r + skin), z - nz * (r + skin), nx, ny, nz);
	}

	// The body on the ground it was on.
	static function stay():Void {
		body.floor = body.ground.owner;
		if (body.floor != null)
			Colliders3d.touch(body, body.floor);
	}

	// Places a walking body on the ground under it, at most as far down as a slope falls along the way it walked, or a step down of its
	// stepHeight.
	static function land():Void {
		if (isOnGround())
			stay();
		else if (!drop(Math.max(1.5 * walked, body.stepHeight) + 2 * skin))
			return;
		body.grounded = true;
		body.velocity.y = 0;
	}

	// Moves the body down onto the ground within a distance: false when there isn't any.
	static function drop(most:Float):Bool {
		cover(0, -most, 0);
		var part = sweep(0, -most, 0, true);
		if (ground == null)
			return false;
		// The ground counts beside a steep surface met as soon.
		var groundStop = groundAt - skin / groundY / most;
		if ((groundStop - part) * most > 2 * skin)
			return false;
		// Ground nearly as steep as a wall is met far past the distance, though the body rests against it already: down to its stop.
		if (groundStop < part)
			part = groundStop > 0 ? groundStop : 0;
		if (part * most > slack)
			py -= part * most;
		body.floor = ground.owner;
		body.floorX = groundX;
		body.floorY = groundY;
		body.floorZ = groundZ;
		if (ground.owner != null)
			Colliders3d.touch(body, ground.owner);
		// A round body stays on a triangle's face while it is over it.
		body.ground = hx == 0 && hy == 0 && hz == 0 && !ground.oneWay ? ground : null;
		return true;
	}

	// The body's place added to the way it moved in the step.
	static function corner():Void {
		var path = body.path, at = body.pathCount * 3;
		if (body.pathCount >= MOST_CORNERS)
			at -= 3;
		else
			body.pathCount++;
		if (at < path.length) {
			path[at] = px;
			path[at + 1] = py;
			path[at + 2] = pz;
		} else {
			path.push(px);
			path.push(py);
			path.push(pz);
		}
	}

	// The body's push by those it overlaps, against the solids, and the ground followed.
	static function spread():Void {
		var dx = px - body.crowdX,
			dy = py - body.crowdY,
			dz = pz - body.crowdZ;
		px = body.crowdX;
		py = body.crowdY;
		pz = body.crowdZ;
		shove(dx, dy, dz);
		if (body.grounded && body.gravity > 0 && shaped && !isOnGround())
			drop(1.5 * (Math.abs(dx) + Math.abs(dy) + Math.abs(dz)) + 2 * skin);
	}
}
