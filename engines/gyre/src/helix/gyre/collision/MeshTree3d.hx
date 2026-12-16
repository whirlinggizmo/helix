package helix.gyre.collision;

import helix.geometry.MeshData;

/** A mesh's triangles in its own space, in a tree of boxes (a bounding volume hierarchy), so a query of a box or a segment visits the few
	triangles it reaches. Built once for a mesh's data and shared by every collider of the shape (`MeshShape3d`). A triangle without an area is
	left out. */
@:noCompletion
@:allow(helix.gyre)
class MeshTree3d {
	// The most triangles in a leaf.
	static inline final LEAF = 4;

	// The count of trees built, which the tests read.
	static var builds = 0;

	// Each triangle's corners, nine numbers, in the tree's order, and their count.
	final corners:Array<Float> = [];
	var count = 0;
	// Each node's box, six numbers (least x, y, z, then most), and its triangles: a leaf's first and count, or for a node above, its
	// second child's index and a count of 0. The first child follows its node.
	final boxes:Array<Float> = [];
	final firsts:Array<Int> = [];
	final counts:Array<Int> = [];

	// The nodes left to visit in a query.
	static final stack:Array<Int> = [];

	// The tree of a mesh's triangles.
	function new(mesh:MeshData) {
		builds++;
		var positions = mesh.positions, indices = mesh.indices;
		var total = Std.int((indices != null ? indices.length : Std.int(positions.length / 3)) / 3);
		var raw:Array<Float> = [];
		for (t in 0...total) {
			var a = indices != null ? indices[t * 3] : t * 3,
				b = indices != null ? indices[t * 3 + 1] : t * 3 + 1,
				c = indices != null ? indices[t * 3 + 2] : t * 3 + 2;
			if (a < 0 || b < 0 || c < 0 || (a > b ? a : b) * 3 + 2 >= positions.length || c * 3 + 2 >= positions.length)
				continue;
			var ux = positions[b * 3] - positions[a * 3],
				uy = positions[b * 3 + 1] - positions[a * 3 + 1],
				uz = positions[b * 3 + 2] - positions[a * 3 + 2];
			var vx = positions[c * 3] - positions[a * 3],
				vy = positions[c * 3 + 1] - positions[a * 3 + 1],
				vz = positions[c * 3 + 2] - positions[a * 3 + 2];
			var cx = uy * vz - uz * vy,
				cy = uz * vx - ux * vz,
				cz = ux * vy - uy * vx;
			var area = cx * cx + cy * cy + cz * cz;
			if (!(area > 0) || area - area != 0)
				continue;
			for (corner in [a, b, c])
				for (k in 0...3)
					raw.push(positions[corner * 3 + k]);
		}
		count = Std.int(raw.length / 9);
		var order = [for (i in 0...count) i];
		var middles = [
			for (i in 0...count * 3)
				(raw[Std.int(i / 3) * 9 + i % 3] + raw[Std.int(i / 3) * 9 + 3 + i % 3] + raw[Std.int(i / 3) * 9 + 6 + i % 3]) / 3
		];
		if (count > 0)
			build(raw, middles, order, 0, count);
		for (i in order)
			for (k in 0...9)
				corners.push(raw[i * 9 + k]);
	}

	// The node of the triangles from start to end of the order, and those under it.
	function build(raw:Array<Float>, middles:Array<Float>, order:Array<Int>, start:Int, end:Int):Void {
		var node = counts.length;
		counts.push(0);
		firsts.push(0);
		var low = [Math.POSITIVE_INFINITY, Math.POSITIVE_INFINITY, Math.POSITIVE_INFINITY],
			high = [Math.NEGATIVE_INFINITY, Math.NEGATIVE_INFINITY, Math.NEGATIVE_INFINITY];
		var middleLow = low.copy(), middleHigh = high.copy();
		for (i in start...end) {
			var t = order[i];
			for (k in 0...9) {
				var v = raw[t * 9 + k], a = k % 3;
				if (v < low[a])
					low[a] = v;
				if (v > high[a])
					high[a] = v;
			}
			for (a in 0...3) {
				var m = middles[t * 3 + a];
				if (m < middleLow[a])
					middleLow[a] = m;
				if (m > middleHigh[a])
					middleHigh[a] = m;
			}
		}
		for (a in 0...3)
			boxes.push(low[a]);
		for (a in 0...3)
			boxes.push(high[a]);
		var axis = 0;
		for (a in 1...3)
			if (middleHigh[a] - middleLow[a] > middleHigh[axis] - middleLow[axis])
				axis = a;
		if (end - start <= LEAF || !(middleHigh[axis] > middleLow[axis])) {
			firsts[node] = start;
			counts[node] = end - start;
			return;
		}
		var half = (start + end) >> 1;
		select(middles, order, start, end - 1, half, axis);
		build(raw, middles, order, start, half);
		firsts[node] = counts.length;
		build(raw, middles, order, half, end);
	}

	// The order from first to last arranged so the triangle at k is the one sorted there by its middle along an axis, those before it
	// not after it, and those after not before (a selection).
	static function select(middles:Array<Float>, order:Array<Int>, first:Int, last:Int, k:Int, axis:Int):Void {
		while (last > first) {
			var pivot = middles[order[(first + last) >> 1] * 3 + axis];
			var i = first, j = last;
			while (i <= j) {
				while (middles[order[i] * 3 + axis] < pivot)
					i++;
				while (middles[order[j] * 3 + axis] > pivot)
					j--;
				if (i <= j) {
					var t = order[i];
					order[i] = order[j];
					order[j] = t;
					i++;
					j--;
				}
			}
			if (k <= j)
				last = j;
			else if (k >= i)
				first = i;
			else
				return;
		}
	}

	// Writes the triangles whose boxes a box reaches, by their index, and returns their count.
	function find(left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float, out:Array<Int>):Int {
		if (count == 0)
			return 0;
		var found = 0, depth = 0;
		stack[0] = 0;
		depth = 1;
		while (depth > 0) {
			var node = stack[--depth];
			var b = node * 6;
			if (boxes[b] > right || boxes[b + 3] < left || boxes[b + 1] > top || boxes[b + 4] < bottom || boxes[b + 2] > front || boxes[b + 5] < back)
				continue;
			var n = counts[node];
			if (n == 0) {
				push(depth++, firsts[node]);
				push(depth++, node + 1);
				continue;
			}
			var first = firsts[node];
			for (t in first...first + n) {
				var c = t * 9;
				var x0 = corners[c], x1 = corners[c + 3], x2 = corners[c + 6];
				var y0 = corners[c + 1],
					y1 = corners[c + 4],
					y2 = corners[c + 7];
				var z0 = corners[c + 2],
					z1 = corners[c + 5],
					z2 = corners[c + 8];
				if ((x0 < x1 ? (x0 < x2 ? x0 : x2) : (x1 < x2 ? x1 : x2)) > right
					|| (x0 > x1 ? (x0 > x2 ? x0 : x2) : (x1 > x2 ? x1 : x2)) < left
						|| (y0 < y1 ? (y0 < y2 ? y0 : y2) : (y1 < y2 ? y1 : y2)) > top
							|| (y0 > y1 ? (y0 > y2 ? y0 : y2) : (y1 > y2 ? y1 : y2)) < bottom
								|| (z0 < z1 ? (z0 < z2 ? z0 : z2) : (z1 < z2 ? z1 : z2)) > front
									|| (z0 > z1 ? (z0 > z2 ? z0 : z2) : (z1 > z2 ? z1 : z2)) < back)
					continue;
				if (found < out.length)
					out[found] = t;
				else
					out.push(t);
				found++;
			}
		}
		return found;
	}

	// Writes the triangles in the boxes a segment from x, y, z by dx, dy, dz reaches, by their index, and returns their count.
	function findAlong(x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float, out:Array<Int>):Int {
		if (count == 0)
			return 0;
		var found = 0, depth = 1;
		stack[0] = 0;
		while (depth > 0) {
			var node = stack[--depth];
			if (!crosses(node * 6, x, y, z, dx, dy, dz))
				continue;
			var n = counts[node];
			if (n == 0) {
				push(depth++, firsts[node]);
				push(depth++, node + 1);
				continue;
			}
			var first = firsts[node];
			for (t in first...first + n) {
				if (found < out.length)
					out[found] = t;
				else
					out.push(t);
				found++;
			}
		}
		return found;
	}

	static inline function push(at:Int, node:Int):Void
		if (at < stack.length)
			stack[at] = node;
		else
			stack.push(node);

	// Whether a segment reaches a node's box, a little widened against the rounding.
	function crosses(b:Int, x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Bool {
		var enter = 0., leave = 1.;
		for (a in 0...3) {
			var p = a == 0 ? x : a == 1 ? y : z,
				d = a == 0 ? dx : a == 1 ? dy : dz;
			var low = boxes[b + a], high = boxes[b + 3 + a];
			var pad = (high - low) * 1e-9 + 1e-9;
			low -= pad;
			high += pad;
			if (d == 0) {
				if (p < low || p > high)
					return false;
				continue;
			}
			var t0 = (low - p) / d, t1 = (high - p) / d;
			if (t0 > t1) {
				var t = t0;
				t0 = t1;
				t1 = t;
			}
			if (t0 > enter)
				enter = t0;
			if (t1 < leave)
				leave = t1;
			if (enter > leave)
				return false;
		}
		return true;
	}
}
