package helix.gyre.collision;

/** A body's motion in a step: against the solids around it, gathered once for a step's move, the body tested as a point against the
	solids widened by it (`WorldShape2d`).

	The body's shape is tested `skin` smaller on every side than it is, and a move stops `skin` before a surface. So the body rests
	exactly against the surface, the rounding of its place never places it inside, and it slides along a floor of many pieces without
	meeting the side of the next one. */
@:noCompletion
@:access(helix.gyre)
@:allow(helix.gyre)
class Motion2d {
	// How far up a normal points, at least, for a one-way collider to stop a body, and how far down for a surface to be a ceiling: a
	// little less than at 45 degrees.
	static inline final GROUND = .7;
	// The most surfaces a move meets in a step, and the most pieces a long move is tested in.
	static inline final MOST_HITS = 8;
	static inline final MOST_PIECES = 4096;
	// The most corners of a way recorded.
	static inline final MOST_CORNERS = 10;

	// The body, its layer's colliders, its middle, and its shape skin smaller: a box's half size, or a circle's radius.
	static var body:Null<Body2d>;
	static var world:Null<Colliders2d>;
	static var px = 0.;
	static var py = 0.;
	static var hx = 0.;
	static var hy = 0.;
	static var r = 0.;
	static var skin = 0.;
	// The least a body is moved by a correction.
	static var slack = 0.;
	// Whether the body's shape is tested.
	static var shaped = false;
	// How far up a normal points at least, as a y below 0, for the surface to be the body's ground (Body2d.maxSlope).
	static var groundLimit = 0.;

	// The shapes gathered, and the box they were gathered in.
	static final shapes:Array<WorldShape2d> = [];
	static var shapeCount = 0;
	static var gathered = false;
	static var gatheredLeft = 0.;
	static var gatheredTop = 0.;
	static var gatheredRight = 0.;
	static var gatheredBottom = 0.;
	static final found:Array<Collider2d> = [];
	// The collider and the tile layer not tested now, or null.
	static var ignored:Null<Collider2d> = null;
	static var ignoredTiles:Null<TileLayer2d> = null;

	// The last sweep's hit: the shape and the normal; and the first ground it met, and when.
	static var hit:Null<WorldShape2d> = null;
	static var hitX = 0.;
	static var hitY = 0.;
	static var ground:Null<WorldShape2d> = null;
	static var groundX = 0.;
	static var groundY = 0.;
	static var groundAt = 0.;

	// A body read, to be moved.
	static function begin(moving:Body2d):Void {
		body = moving;
		world = moving.colliders;
		px = moving.px;
		py = moving.py;
		gathered = false;
		ignored = null;
		ignoredTiles = null;
		groundLimit = moving.groundY;
		var shape = moving.worldShape;
		shaped = shape.valid;
		var least = Math.min(shape.ax, shape.ay) / 64;
		skin = least < 1 / 32 ? least : 1 / 32;
		slack = skin / 8;
		if (shape.radius > 0) {
			hx = hy = 0;
			r = shape.radius - skin;
		} else {
			hx = shape.ax - skin;
			hy = shape.ay - skin;
			r = 0;
		}
	}

	// The body's place written.
	static function end():Void {
		body.px = px;
		body.py = py;
		body = null;
	}

	// The shapes around the body gathered, for a move by dx, dy: not again while the last gathered are enough.
	static function cover(dx:Float, dy:Float):Void {
		var wide = hx + r + 4 * skin, tall = hy + r + 4 * skin;
		var left = px - wide,
			right = px + wide,
			top = py - tall,
			bottom = py + tall;
		if (dx < 0)
			left += dx;
		else
			right += dx;
		if (dy < 0)
			top += dy;
		else
			bottom += dy;
		if (gathered && left >= gatheredLeft && right <= gatheredRight && top >= gatheredTop && bottom <= gatheredBottom)
			return;
		gathered = true;
		var margin = (wide > tall ? wide : tall) * .25;
		gatheredLeft = left - margin;
		gatheredTop = top - margin;
		gatheredRight = right + margin;
		gatheredBottom = bottom + margin;
		gather(gatheredLeft, gatheredTop, gatheredRight, gatheredBottom);
	}

	static function gather(left:Float, top:Float, right:Float, bottom:Float):Void {
		shapeCount = 0;
		var count = world.grid.find(left, top, right, bottom, found);
		for (i in 0...count) {
			var collider = found[i];
			if (!collider.isTrigger && !collider.isBody && Colliders2d.meet(body, collider)) {
				var shape = collider.worldShape;
				shape.oneWay = collider.oneWay;
				shape.owner = collider;
				add(shape);
			}
		}
		if (Colliders2d.source != null && body.mask & 1 != 0)
			Colliders2d.source.gather(world.layer, left, top, right, bottom);
	}

	// A shape added to those gathered.
	static function add(shape:WorldShape2d):Void {
		shape.stuck = false;
		if (shapeCount < shapes.length)
			shapes[shapeCount] = shape;
		else
			shapes.push(shape);
		shapeCount++;
	}

	// The part of a move by dx, dy that the body completes before it is stopped, 0 to 1, against the shapes gathered: writes the hit, and
	// the ground.
	static function sweep(dx:Float, dy:Float):Float {
		hit = ground = null;
		groundAt = Math.POSITIVE_INFINITY;
		var length = Math.sqrt(dx * dx + dy * dy);
		var first = 1 + 8 * skin / length, part = 1.;
		WorldShape2d.tolerance = skin;
		for (i in 0...shapeCount) {
			var shape = shapes[i];
			if ((ignored != null && shape.owner == ignored) || (ignoredTiles != null && shape.tileLayer == ignoredTiles))
				continue;
			if (!shape.sweep(px, py, hx, hy, r, dx, dy))
				continue;
			var at = WorldShape2d.hitAt,
				nx = WorldShape2d.normalX,
				ny = WorldShape2d.normalY;
			if (shape.oneWay && ny > -GROUND)
				continue;
			var against = -(dx * nx + dy * ny);
			if (!(against > 0))
				continue;
			var stop = at - skin / against;
			if (!(stop < 1))
				continue;
			if (stop < 0)
				stop = 0;
			if (ny <= groundLimit && at < groundAt) {
				ground = shape;
				groundX = nx;
				groundY = ny;
				groundAt = at;
			}
			if (at >= first)
				continue;
			first = at;
			part = stop;
			hit = shape;
			hitX = nx;
			hitY = ny;
		}
		return part;
	}

	// How long a move is tested at once, so few shapes are gathered for each part.
	static function pieceLength():Float {
		var length = 4 * world.grid.cellSize;
		var source = Colliders2d.source;
		if (source != null && 16 * source.smallest < length || length == 0)
			length = source == null ? Math.POSITIVE_INFINITY : 16 * source.smallest;
		var size = 2 * Math.max(hx, hy) + 2 * r;
		return length > size ? length : size;
	}

	// Moves the body by dx, dy, sliding along what it meets, its velocity unchanged.
	static function shove(dx:Float, dy:Float):Void {
		if (!shaped) {
			px += dx;
			py += dy;
			return;
		}
		var most = pieceLength();
		var hits = 0, pieces = 0;
		while (hits < 4 && pieces < MOST_PIECES) {
			var length = Math.sqrt(dx * dx + dy * dy);
			if (!(length > slack * 1e-3))
				return;
			var piece = length > most ? most / length : 1;
			cover(dx * piece, dy * piece);
			var part = sweep(dx * piece, dy * piece) * piece;
			px += dx * part;
			py += dy * part;
			if (hit == null && piece == 1)
				return;
			dx *= 1 - part;
			dy *= 1 - part;
			if (hit == null) {
				pieces++;
				continue;
			}
			hits++;
			var against = dx * hitX + dy * hitY;
			dx -= hitX * against;
			dy -= hitY * against;
		}
	}

	// Moves the body out of the solids it is inside, the deepest first, each time the shortest way and at most to another solid.
	static function bringOut():Void {
		if (!shaped)
			return;
		cover(0, 0);
		// Whether the body's middle is inside a tile that another solid blocked the way out of.
		var trapped = false;
		for (_ in 0...8) {
			var deepest = slack, worst:Null<WorldShape2d> = null, outX = 0., outY = 0., buried = false;
			for (i in 0...shapeCount) {
				var shape = shapes[i];
				if (shape.oneWay || shape.stuck)
					continue;
				var apart = shape.separation(px, py, hx, hy, r);
				if (apart == WorldShape2d.BURIED)
					buried = true;
				if (skin - apart > deepest) {
					deepest = skin - apart;
					worst = shape;
					outX = WorldShape2d.normalX;
					outY = WorldShape2d.normalY;
				}
			}
			if (worst == null) {
				if (buried || trapped)
					escape();
				return;
			}
			cover(outX * deepest, outY * deepest);
			var part = sweep(outX * deepest, outY * deepest);
			px += outX * deepest * part;
			py += outY * deepest * part;
			if (deepest * part < slack) {
				worst.stuck = true;
				if (worst.tileLayer != null && deepest > Math.min(hx, hy) + r)
					trapped = true;
			}
		}
	}

	// Moves the body out of tiles it is deep inside, or whose way out another solid blocked: to the nearest free place up, down, left or right.
	static function escape():Void {
		var fromX = px, fromY = py;
		var size = Math.max(hx, hy) + r;
		for (step in 1...129)
			for (way in 0...4) {
				var x = way == 2 ? -size * step : way == 3 ? size * step : 0;
				var y = way == 0 ? -size * step : way == 1 ? size * step : 0;
				px = fromX + x;
				py = fromY + y;
				cover(0, 0);
				if (!isFree())
					continue;
				cover(-x, -y);
				var part = sweep(-x, -y);
				px -= x * part;
				py -= y * part;
				return;
			}
		px = fromX;
		py = fromY;
	}

	static function isFree():Bool {
		for (i in 0...shapeCount) {
			var shape = shapes[i];
			if (shape.oneWay)
				continue;
			var inner = shape.innerFaces;
			shape.innerFaces = 0;
			var apart = shape.separation(px, py, hx, hy, r);
			shape.innerFaces = inner;
			if (apart < 0)
				return false;
		}
		return true;
	}

	// Moves the body with the collider or the tile layer it stands on, when that moved in this step: the place under the body's middle
	// moved with it.
	static function carry():Void {
		var floor = body.floor,
			tiles = body.floorTiles,
			move:Null<SolidMove2d> = null;
		if (floor != null) {
			if (floor.move.moved && !floor.isTrigger && floor.colliders == world && Colliders2d.meet(body, floor))
				move = floor.move;
		} else if (tiles != null && Colliders2d.source != null && body.mask & 1 != 0)
			move = Colliders2d.source.moveUnder(world.layer, tiles, body.floorColumn, body.floorRow);
		if (move == null)
			return;
		var y = py + hy + r;
		ignored = floor;
		ignoredTiles = tiles;
		shove(move.moveX(px, y) - px, move.moveY(px, y) - y);
		ignored = null;
		ignoredTiles = null;
	}

	// Pushes the body by a solid collider that moved in this step, when it moved into it: the body's way against the collider where it is
	// now, from where the body would be had it moved along. One that the body stands on has moved it along.
	static function pushBy(collider:Collider2d):Void {
		if (!shaped || collider == body.floor)
			return;
		var move = collider.move;
		var fromX = move.moveX(px, py), fromY = move.moveY(px, py);
		var dx = px - fromX, dy = py - fromY;
		WorldShape2d.tolerance = skin;
		if (!collider.worldShape.sweep(fromX, fromY, hx, hy, r, dx, dy))
			return;
		var nx = WorldShape2d.normalX, ny = WorldShape2d.normalY;
		if (collider.oneWay && ny > -GROUND)
			return;
		pushOut(dx, dy, WorldShape2d.hitAt, nx, ny, collider, null);
	}

	// Pushes the body by a solid tile layer that moved in this step, when it moved into it: the body's way against the layer's tiles
	// where they are now, from where the body would be had it moved along, the first met. One that the body stands on has moved it along.
	static function pushByTiles(tiles:TileLayer2d, move:SolidMove2d):Void {
		if (!shaped || tiles == body.floorTiles)
			return;
		var fromX = move.moveX(px, py), fromY = move.moveY(px, py);
		var dx = px - fromX, dy = py - fromY;
		var length = Math.sqrt(dx * dx + dy * dy);
		if (!(length > slack * 1e-3) || !WorldShape2d.finite(length))
			return;
		// The way in pieces, so few tiles are gathered for each.
		var x = px, y = py;
		var piece = pieceLength() / length;
		if (piece > 1)
			piece = 1;
		var done = 0., firstAt = Math.POSITIVE_INFINITY, nx = 0., ny = 0., pieces = 0;
		px = fromX;
		py = fromY;
		while (done < 1 && pieces++ < MOST_PIECES) {
			var part = piece < 1 - done ? piece : 1 - done;
			cover(dx * part, dy * part);
			WorldShape2d.tolerance = skin;
			for (i in 0...shapeCount) {
				var shape = shapes[i];
				if (shape.tileLayer != tiles || !shape.sweep(px, py, hx, hy, r, dx * part, dy * part))
					continue;
				var at = done + WorldShape2d.hitAt * part;
				if (at < firstAt && dx * WorldShape2d.normalX + dy * WorldShape2d.normalY < 0) {
					firstAt = at;
					nx = WorldShape2d.normalX;
					ny = WorldShape2d.normalY;
				}
			}
			if (firstAt <= done + part)
				break;
			px += dx * part;
			py += dy * part;
			done += part;
		}
		px = x;
		py = y;
		if (firstAt < Math.POSITIVE_INFINITY)
			pushOut(dx, dy, firstAt, nx, ny, null, tiles);
	}

	// Moves the body out of a solid that moved into it, met at a part of the way it moved by dx, dy toward the body, along the surface's
	// normal: the rest of the way is along the surface.
	static function pushOut(dx:Float, dy:Float, at:Float, nx:Float, ny:Float, collider:Null<Collider2d>, tiles:Null<TileLayer2d>):Void {
		var against = -(dx * nx + dy * ny);
		if (!(against > 0))
			return;
		var stop = at - skin / against;
		if (!(stop < 1))
			return;
		if (stop < 0)
			stop = 0;
		var out = against * (1 - stop);
		ignored = collider;
		ignoredTiles = tiles;
		shove(nx * out, ny * out);
		ignored = null;
		ignoredTiles = null;
	}

	// Moves the body by its velocity for a step.
	static function advance(seconds:Float):Void {
		var velocity = body.velocity;
		var gravity = body.gravity;
		var falls = gravity > 0;
		var walking = falls && body.grounded && !body.wedged && velocity.y >= 0;
		// A jump, the velocity set up, as the step begins.
		var jumped = velocity.y < 0;
		body.wedged = false;
		velocity.y += gravity * seconds;
		if (velocity.y > body.maxFallSpeed)
			velocity.y = body.maxFallSpeed;
		if (!WorldShape2d.finite(velocity.x) || !WorldShape2d.finite(velocity.y))
			velocity.set(0, 0);
		body.grounded = false;
		body.blockedX = body.blockedY = 0;
		body.floor = null;
		body.floorTiles = null;
		body.pathCount = 0;
		corner();
		if (!shaped) {
			px += velocity.x * seconds;
			py += velocity.y * seconds;
		} else if (slide(seconds, falls, walking))
			land();
		corner();
		if (body.grounded) {
			body.blockedY = 1;
			body.airSeconds = 0;
		} else if (jumped || velocity.y < 0)
			body.airSeconds = Math.POSITIVE_INFINITY;
		else
			body.airSeconds += seconds;
	}

	// The length of the way walked in the step.
	static var walked = 0.;

	// The body's move in a step, its velocity cut by what it meets. Returns whether it walks at the end: it did before, or landed.
	static function slide(seconds:Float, falls:Bool, walking:Bool):Bool {
		var velocity = body.velocity;
		var dx = velocity.x * seconds, dy = velocity.y * seconds;
		walked = 0;
		if (walking) {
			// Along the ground, at the speed across.
			dy = dx * body.floorX;
			dx = dx * -body.floorY;
		}
		var most = pieceLength();
		var hits = 0, pieces = 0;
		var wedgedLeft = false, wedgedRight = false;
		while (hits < MOST_HITS && pieces < MOST_PIECES) {
			var length = Math.sqrt(dx * dx + dy * dy);
			if (!(length > slack * 1e-3))
				break;
			var piece = length > most ? most / length : 1;
			cover(dx * piece, dy * piece);
			var part = sweep(dx * piece, dy * piece) * piece;
			px += dx * part;
			py += dy * part;
			if (walking)
				walked += length * part;
			if (hit == null && piece == 1)
				break;
			dx *= 1 - part;
			dy *= 1 - part;
			if (hit == null) {
				pieces++;
				continue;
			}
			hits++;
			corner();
			if (hit.owner != null)
				Colliders2d.touch(body, hit.owner);
			var nx = hitX, ny = hitY;
			var isGround = ny <= groundLimit;
			if (isGround && falls && (walking || velocity.y >= 0)) {
				// Landed, or walked onto another slope: the rest of the way is along it.
				var across = walking ? (dx < 0 ? -1 : 1) * Math.sqrt(dx * dx + dy * dy) : dx;
				walking = true;
				velocity.y = 0;
				dx = across * -ny;
				dy = across * nx;
				body.floorX = nx;
				body.floorY = ny;
				continue;
			}
			if (walking) {
				// A wall, or a ceiling over a slope, ends the walk.
				body.blockedX = dx > 0 ? 1 : -1;
				velocity.x = 0;
				break;
			}
			if (isGround) {
				if (!falls) {
					body.grounded = true;
					setFloor(hit);
				}
				body.blockedY = 1;
			} else if (ny >= GROUND)
				body.blockedY = -1;
			else
				body.blockedX = nx > 0 ? -1 : 1;
			var against = velocity.x * nx + velocity.y * ny;
			if (against < 0) {
				var upBefore = velocity.y < 0 ? velocity.y : 0;
				velocity.x -= nx * against;
				velocity.y -= ny * against;
				if (falls && ny < 0 && velocity.y < upBefore) {
					// A steep slope doesn't raise a body that moves into it.
					velocity.x = 0;
					velocity.y += ny * against;
				}
			}
			against = dx * nx + dy * ny;
			if (against < 0) {
				var upBefore = dy < 0 ? dy : 0;
				dx -= nx * against;
				dy -= ny * against;
				if (falls && ny < 0 && dy < upBefore) {
					dx = 0;
					dy += ny * against;
				}
			}
			if (falls && ny < 0 && !isGround) {
				if (nx > 0)
					wedgedLeft = true;
				else
					wedgedRight = true;
			}
		}
		if (wedgedLeft && wedgedRight && !walking) {
			// Between two steep slopes, the body rests on both.
			body.grounded = body.wedged = true;
			if (velocity.y > 0)
				velocity.y = 0;
		}
		return walking;
	}

	// Places a walking body on the ground under it, at most as far down as a slope falls along the way it walked.
	static function land():Void
		if (drop(1.5 * walked + 2 * skin)) {
			body.grounded = true;
			body.velocity.y = 0;
		}

	// Moves the body down onto the ground within a distance: false when there isn't any.
	static function drop(most:Float):Bool {
		cover(0, most);
		var part = sweep(0, most);
		if (ground == null)
			return false;
		// The ground counts beside a steep surface met as soon.
		var groundStop = groundAt + skin / groundY / most;
		if ((groundStop - part) * most > 2 * skin)
			return false;
		// Ground nearly as steep as a wall is met far past the distance, though the body rests against it already: down to its stop.
		if (groundStop < part)
			part = groundStop > 0 ? groundStop : 0;
		if (part * most > slack)
			py += part * most;
		setFloor(ground);
		body.floorX = groundX;
		body.floorY = groundY;
		if (ground.owner != null)
			Colliders2d.touch(body, ground.owner);
		return true;
	}

	// The body stands on a shape: a collider's, or a tile's.
	static function setFloor(shape:WorldShape2d):Void {
		body.floor = shape.owner;
		body.floorTiles = shape.tileLayer;
		body.floorColumn = shape.column;
		body.floorRow = shape.row;
	}

	// The body's place added to the way it moved in the step.
	static function corner():Void {
		var path = body.path, at = body.pathCount * 2;
		if (body.pathCount >= MOST_CORNERS)
			at -= 2;
		else
			body.pathCount++;
		if (at < path.length) {
			path[at] = px;
			path[at + 1] = py;
		} else {
			path.push(px);
			path.push(py);
		}
	}

	// The body's push by those it overlaps, against the solids, and the ground followed.
	static function spread():Void {
		var dx = px - body.crowdX, dy = py - body.crowdY;
		px = body.crowdX;
		py = body.crowdY;
		shove(dx, dy);
		if (body.grounded && body.gravity > 0 && shaped)
			drop(1.5 * (Math.abs(dx) + Math.abs(dy)) + 2 * skin);
	}
}
