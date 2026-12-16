package helix.gyre;

import haxe.ds.ReadOnlyArray;

/** Represents animations placed at points of a plane and blended by a position on it, as Godot's 2D blend space: a character's runs
	forward, back, left and right placed around its idle, blended by the direction it moves in relative to where it faces.

	A layer plays it (`AnimationLayer3d.playBlendSpace`) and sets its position (`AnimationLayer3d.setBlendPosition`). One blend space is
	shared by every model that plays it, as it names its animations rather than containing them.

	The points are joined into triangles, and a position is blended from the three animations at the corners of the triangle it is in,
	each weighted by how near the position is to it. A position outside the points is moved to the nearest place on their outline.
	Points that all lie on one line blend the two animations either side of the position, and a single point plays its animation alone.

	Its animations are played in step: each at the same fraction of its own length, moved by its phase (`add`), so two runs' footfalls
	stay together. The blend's
	length is its animations' lengths averaged by their weights.

	```haxe
	var running = new BlendSpace();
	running.add("Idle", 0, 0);
	running.add("Run", 0, 1);
	running.add("Run_Back", 0, -1);
	running.add("Run_Left", -1, 0);
	running.add("Run_Right", 1, 0);
	hero.base.playBlendSpace(running);
	hero.base.setBlendPosition(right * speed, forward * speed);
	``` */
@:allow(helix.gyre)
class BlendSpace {
	/** Creates a blend space without any animation. */
	public function new() {}

	/** Gets the names of the animations placed, in the order they were added. */
	public var animationNames(get, never):ReadOnlyArray<String>;

	// The points, by the order added.
	final names:Array<String> = [];
	final xs:Array<Float> = [];
	final ys:Array<Float> = [];
	final phases:Array<Float> = [];
	// The triangles, three points' indices each, and the outline's edges, two each: found again after a point is added (built false).
	final triangles:Array<Int> = [];
	final outline:Array<Int> = [];
	// For points all on one line: the line's start and way along it (of length 1), and the points' order along it.
	var lineX = 0.;
	var lineY = 0.;
	var lineDX = 1.;
	var lineDY = 0.;
	final order:Array<Int> = [];
	var built = false;
	// Incremented by each point added, so a layer playing the blend space locates its animations again.
	var version = 0;

	static inline final ROUNDING = 1e-9;

	function get_animationNames():ReadOnlyArray<String>
		return names;

	/** Places an animation at a point. An animation can be placed at several points.

		@param animationName  The animation's name, as a layer plays it (`AnimationLayer3d.play`).
		@param x  The point's place across, such as the hero's right.
		@param y  The point's place along, such as the hero's way ahead.
		@param phase  Optional. Where in its cycle the animation is when the others start theirs, a fraction of its length from 0 to 1:
			0 by default. It lines up animations whose cycles start at different moments: a run that lifts its left foot halfway through
			its cycle, placed at 0.5, lifts it as a run that lifts it at its start does. */
	public function add(animationName:String, x:Float, y:Float, phase:Float = 0):Void {
		names.push(animationName);
		xs.push(x);
		ys.push(y);
		phases.push(phase - Math.ffloor(phase));
		built = false;
		version++;
	}

	// The points joined: the triangles whose circles don't contain another point (Delaunay's), and the edges of one triangle alone, the
	// outline; or the points' order along their line when they all lie on one.
	function build():Void {
		built = true;
		triangles.resize(0);
		outline.resize(0);
		order.resize(0);
		var n = names.length;
		if (n == 0)
			return;
		// The line through the first point and the point farthest from it, and whether every point lies on it.
		var far = 0, most = 0.;
		for (i in 1...n) {
			var d = (xs[i] - xs[0]) * (xs[i] - xs[0]) + (ys[i] - ys[0]) * (ys[i] - ys[0]);
			if (d > most) {
				most = d;
				far = i;
			}
		}
		lineX = xs[0];
		lineY = ys[0];
		var length = Math.sqrt(most);
		lineDX = length > 0 ? (xs[far] - xs[0]) / length : 1;
		lineDY = length > 0 ? (ys[far] - ys[0]) / length : 0;
		var scale = length > 0 ? length : 1;
		for (a in 0...n)
			for (b in a + 1...n)
				for (c in b + 1...n) {
					var area = cross(a, b, c);
					if (Math.abs(area) <= ROUNDING * scale * scale)
						continue;
					// Each triangle wound counterclockwise.
					var q = area > 0 ? b : c, r = area > 0 ? c : b;
					var empty = true;
					for (d in 0...n)
						if (d != a && d != q && d != r && inCircle(a, q, r, d, scale)) {
							empty = false;
							break;
						}
					if (empty && !overlaps(a, q, r, scale)) {
						triangles.push(a);
						triangles.push(q);
						triangles.push(r);
					}
				}
		if (triangles.length == 0) {
			for (i in 0...n)
				order.push(i);
			order.sort((p, q) -> {
				var a = along(p), b = along(q);
				return a < b ? -1 : a > b ? 1 : p - q;
			});
			return;
		}
		// The outline: each triangle's edge that another triangle doesn't share.
		var count = Std.int(triangles.length / 3);
		for (t in 0...count)
			for (e in 0...3) {
				var p = triangles[t * 3 + e],
					q = triangles[t * 3 + (e + 1) % 3];
				var shared = false;
				for (u in 0...count)
					if (u != t)
						for (f in 0...3)
							if (triangles[u * 3 + f] == q && triangles[u * 3 + (f + 1) % 3] == p)
								shared = true;
				if (!shared) {
					outline.push(p);
					outline.push(q);
				}
			}
	}

	// Twice the signed area of three points' triangle: above 0 when they turn counterclockwise.
	inline function cross(a:Int, b:Int, c:Int):Float
		return (xs[b] - xs[a]) * (ys[c] - ys[a]) - (ys[b] - ys[a]) * (xs[c] - xs[a]);

	// Whether a point is strictly within the circle through a counterclockwise triangle's corners.
	function inCircle(a:Int, b:Int, c:Int, d:Int, scale:Float):Bool {
		var ax = xs[a] - xs[d],
			ay = ys[a] - ys[d],
			bx = xs[b] - xs[d],
			by = ys[b] - ys[d],
			cx = xs[c] - xs[d],
			cy = ys[c] - ys[d];
		var det = (ax * ax
			+ ay * ay) * (bx * cy - cx * by)
			- (bx * bx + by * by) * (ax * cy - cx * ay)
			+ (cx * cx + cy * cy) * (ax * by - bx * ay);
		return det > ROUNDING * scale * scale * scale * scale;
	}

	// Whether a triangle found overlaps one found before it, as four points on one circle form two pairs of triangles: their insides
	// meet unless an edge of one has both wholly on its two sides (the separating axis).
	function overlaps(a:Int, b:Int, c:Int, scale:Float):Bool {
		var count = Std.int(triangles.length / 3);
		for (t in 0...count)
			if (!apart(a, b, c, triangles[t * 3], triangles[t * 3 + 1], triangles[t * 3 + 2], scale)
				&& !apart(triangles[t * 3], triangles[t * 3 + 1], triangles[t * 3 + 2], a, b, c, scale))
				return true;
		return false;
	}

	// Whether an edge of a counterclockwise triangle has another triangle's three corners on its outer side, or on it.
	function apart(a:Int, b:Int, c:Int, p:Int, q:Int, r:Int, scale:Float):Bool {
		var corners = [a, b, c];
		for (e in 0...3) {
			var u = corners[e], v = corners[(e + 1) % 3];
			inline function side(w:Int):Float
				return (xs[v] - xs[u]) * (ys[w] - ys[u]) - (ys[v] - ys[u]) * (xs[w] - xs[u]);
			var slack = ROUNDING * scale * scale;
			if (side(p) <= slack && side(q) <= slack && side(r) <= slack)
				return true;
		}
		return false;
	}

	// A point's place along the points' line.
	inline function along(i:Int):Float
		return (xs[i] - lineX) * lineDX + (ys[i] - lineY) * lineDY;

	// Each point's weight at a position, written into weights (one a point, summing to 1).
	function computeWeights(x:Float, y:Float, weights:Array<Float>):Void {
		if (!built)
			build();
		var n = names.length;
		for (i in 0...n)
			weights[i] = 0;
		if (n == 0)
			return;
		if (n == 1) {
			weights[0] = 1;
			return;
		}
		if (triangles.length == 0) {
			// On a line: between the two points either side, or the end's.
			var s = (x - lineX) * lineDX + (y - lineY) * lineDY;
			var first = order[0], last = order[order.length - 1];
			if (s <= along(first)) {
				weights[first] = 1;
				return;
			}
			if (s >= along(last)) {
				weights[last] = 1;
				return;
			}
			for (k in 0...order.length - 1) {
				var p = order[k], q = order[k + 1];
				var a = along(p), b = along(q);
				if (s >= a && s <= b) {
					var t = b > a ? (s - a) / (b - a) : 0;
					weights[p] = 1 - t;
					weights[q] += t;
					return;
				}
			}
			return;
		}
		var count = Std.int(triangles.length / 3);
		for (t in 0...count) {
			var a = triangles[t * 3],
				b = triangles[t * 3 + 1],
				c = triangles[t * 3 + 2];
			var area = cross(a, b, c);
			var wa = ((xs[b] - x) * (ys[c] - y) - (ys[b] - y) * (xs[c] - x)) / area,
				wb = ((xs[c] - x) * (ys[a] - y) - (ys[c] - y) * (xs[a] - x)) / area;
			var wc = 1 - wa - wb;
			if (wa >= -ROUNDING && wb >= -ROUNDING && wc >= -ROUNDING) {
				weights[a] += clamp(wa);
				weights[b] += clamp(wb);
				weights[c] += clamp(wc);
				normalize(weights, n);
				return;
			}
		}
		// Outside: the nearest place on the outline.
		var best = Math.POSITIVE_INFINITY, bp = 0, bq = 0, bt = 0.;
		var e = 0;
		while (e < outline.length) {
			var p = outline[e], q = outline[e + 1];
			var dx = xs[q] - xs[p], dy = ys[q] - ys[p];
			var ll = dx * dx + dy * dy;
			var t = ll > 0 ? ((x - xs[p]) * dx + (y - ys[p]) * dy) / ll : 0;
			t = t < 0 ? 0 : t > 1 ? 1 : t;
			var ox = xs[p] + dx * t - x, oy = ys[p] + dy * t - y;
			var d = ox * ox + oy * oy;
			if (d < best) {
				best = d;
				bp = p;
				bq = q;
				bt = t;
			}
			e += 2;
		}
		weights[bp] += 1 - bt;
		weights[bq] += bt;
	}

	static inline function clamp(w:Float):Float
		return w < 0 ? 0 : w > 1 ? 1 : w;

	static function normalize(weights:Array<Float>, n:Int):Void {
		var sum = 0.;
		for (i in 0...n)
			sum += weights[i];
		if (sum > 0)
			for (i in 0...n)
				weights[i] /= sum;
	}
}
