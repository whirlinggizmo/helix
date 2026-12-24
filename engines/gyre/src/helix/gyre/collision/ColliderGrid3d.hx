package helix.gyre.collision;

import helix.gyre.Performance;

/** Colliders of a 3D layer, its bodies or the others, by where they are: a uniform grid of cells, each collider listed in the cells that the box around it
	reaches. A collider that doesn't move isn't visited again. One that reaches over very many cells is listed apart.

	A cell is twice the colliders' usual size across, and twice their usual height, chosen again as their count grows. */
@:noCompletion
@:allow(helix.gyre)
class ColliderGrid3d {
	// The most cells a collider is listed in.
	static inline final MOST_CELLS = 256;
	// The farthest cell from the origin, so a far place doesn't overflow an Int.
	static inline final FARTHEST = 1e8;

	// A cell's side across and its height, 0 until the first collider. They are apart, as a crowd's bodies are taller than they are wide.
	var cellSize = 0.;
	var cellTall = 0.;
	// Every collider listed, in any order, and their count.
	final items:Array<Collider3d> = [];
	var itemCount = 0;
	// The count of colliders at which the cells' size is chosen again.
	var retuneCount = 8;
	// The colliders that reach over too many cells.
	final wide:Array<Collider3d> = [];
	var wideCount = 0;
	// The entries, each a collider in a cell and the next entry of its chain; the first of each chain, by the cells' hashes; and the first
	// free entry.
	var heads:Array<Int> = [for (_ in 0...64) -1];
	final nexts:Array<Int> = [];
	final entries:Array<Null<Collider3d>> = [];
	final columns:Array<Int> = [];
	final rows:Array<Int> = [];
	final layers:Array<Int> = [];
	var free = -1;
	var usedCount = 0;

	// The query running, which marks each collider it has found.
	static var query = 0;

	function new() {}

	// Lists a collider where its shape is now, or moves it there.
	function place(collider:Collider3d):Void {
		var shape = collider.worldShape;
		if (collider.gridIndex < 0) {
			if (cellSize == 0) {
				cellSize = 4 * Math.min(shape.ax, Math.min(shape.ay, shape.az));
				cellTall = Math.max(cellSize, 4 * shape.ay);
			}
			collider.gridIndex = itemCount;
			if (itemCount < items.length)
				items[itemCount] = collider;
			else
				items.push(collider);
			itemCount++;
			if (itemCount >= retuneCount) {
				retuneCount *= 4;
				if (retune())
					return;
			}
			list(collider);
			return;
		}
		if (collider.cellLeft == cellOf(shape.x - shape.ax)
			&& collider.cellBottom == rowOf(shape.y - shape.ay)
			&& collider.cellBack == cellOf(shape.z - shape.az)
			&& collider.cellRight == cellOf(shape.x + shape.ax)
			&& collider.cellTop == rowOf(shape.y + shape.ay)
			&& collider.cellFront == cellOf(shape.z + shape.az))
			return;
		unlist(collider);
		list(collider);
	}

	// Forgets a collider.
	function remove(collider:Collider3d):Void {
		var index = collider.gridIndex;
		if (index < 0)
			return;
		unlist(collider);
		collider.gridIndex = -1;
		itemCount--;
		var last = items[itemCount];
		items[index] = last;
		items[itemCount] = null;
		if (last != collider)
			last.gridIndex = index;
	}

	// The colliders whose boxes a box reaches, written into an array after those already in it, first of them: returns the array's count.
	function find(left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float, out:Array<Collider3d>, first = 0):Int {
		query++;
		var count = first;
		if (itemCount == 0)
			return count;
		var c0 = cellOf(left),
			c1 = cellOf(right),
			r0 = rowOf(bottom),
			r1 = rowOf(top),
			l0 = cellOf(back),
			l1 = cellOf(front);
		// A box over more cells than there are entries visits the colliders instead.
		if ((c1 - c0 + 1.) * (r1 - r0 + 1.) * (l1 - l0 + 1.) > usedCount + 16) {
			for (i in 0...itemCount)
				count = reached(items[i], left, bottom, back, right, top, front, out, count);
			Performance.counting.colliderTestCount += count - first;
			return count;
		}
		for (i in 0...wideCount)
			count = reached(wide[i], left, bottom, back, right, top, front, out, count);
		for (layer in l0...l1 + 1)
			for (row in r0...r1 + 1)
				for (column in c0...c1 + 1) {
					var entry = heads[chainOf(column, row, layer)];
					while (entry >= 0) {
						if (columns[entry] == column && rows[entry] == row && layers[entry] == layer) {
							var collider = entries[entry];
							if (collider.gridQuery != query) {
								collider.gridQuery = query;
								count = reached(collider, left, bottom, back, right, top, front, out, count);
							}
						}
						entry = nexts[entry];
					}
				}
		Performance.counting.colliderTestCount += count - first;
		return count;
	}

	static inline function reached(collider:Collider3d, left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float, out:Array<Collider3d>,
			count:Int):Int {
		var shape = collider.worldShape;
		if (shape.x + shape.ax >= left && shape.x - shape.ax <= right && shape.y + shape.ay >= bottom && shape.y - shape.ay <= top
			&& shape.z + shape.az >= back && shape.z - shape.az <= front) {
			if (count < out.length)
				out[count] = collider;
			else
				out.push(collider);
			return count + 1;
		}
		return count;
	}

	function rowOf(place:Float):Int
		return cellAt(place / cellTall);

	function cellOf(place:Float):Int
		return cellAt(place / cellSize);

	static function cellAt(cell:Float):Int {
		return Math.floor(cell < -FARTHEST ? -FARTHEST : cell > FARTHEST ? FARTHEST : cell);
	}

	// The products fit an Int on every target, so the chains are the same.
	inline function chainOf(column:Int, row:Int, layer:Int):Int
		return (((column & 0x7fff) * 31337) ^ ((row & 0x7fff) * 6101) ^ ((layer & 0x7fff) * 50021)) & (heads.length - 1);

	// Lists a collider in the cells its box reaches.
	function list(collider:Collider3d):Void {
		var shape = collider.worldShape;
		var c0 = collider.cellLeft = cellOf(shape.x - shape.ax),
			r0 = collider.cellBottom = rowOf(shape.y - shape.ay),
			l0 = collider.cellBack = cellOf(shape.z - shape.az),
			c1 = collider.cellRight = cellOf(shape.x + shape.ax),
			r1 = collider.cellTop = rowOf(shape.y + shape.ay),
			l1 = collider.cellFront = cellOf(shape.z + shape.az);
		if ((c1 - c0 + 1.) * (r1 - r0 + 1.) * (l1 - l0 + 1.) > MOST_CELLS) {
			collider.gridWide = true;
			if (wideCount < wide.length)
				wide[wideCount] = collider;
			else
				wide.push(collider);
			wideCount++;
			return;
		}
		collider.gridWide = false;
		for (layer in l0...l1 + 1)
			for (row in r0...r1 + 1)
				for (column in c0...c1 + 1)
					enter(collider, column, row, layer);
	}

	function unlist(collider:Collider3d):Void {
		if (collider.gridWide) {
			for (i in 0...wideCount)
				if (wide[i] == collider) {
					wideCount--;
					wide[i] = wide[wideCount];
					wide[wideCount] = null;
					break;
				}
			return;
		}
		for (layer in collider.cellBack...collider.cellFront + 1)
			for (row in collider.cellBottom...collider.cellTop + 1)
				for (column in collider.cellLeft...collider.cellRight + 1) {
					var chain = chainOf(column, row, layer);
					var entry = heads[chain], before = -1;
					while (entry >= 0) {
						if (entries[entry] == collider && columns[entry] == column && rows[entry] == row && layers[entry] == layer) {
							if (before < 0)
								heads[chain] = nexts[entry];
							else
								nexts[before] = nexts[entry];
							entries[entry] = null;
							nexts[entry] = free;
							free = entry;
							usedCount--;
							break;
						}
						before = entry;
						entry = nexts[entry];
					}
				}
	}

	// An entry of a collider in a cell.
	function enter(collider:Collider3d, column:Int, row:Int, layer:Int):Void {
		var entry = free;
		if (entry >= 0)
			free = nexts[entry];
		else {
			entry = entries.length;
			entries.push(null);
			nexts.push(-1);
			columns.push(0);
			rows.push(0);
			layers.push(0);
		}
		entries[entry] = collider;
		columns[entry] = column;
		rows[entry] = row;
		layers[entry] = layer;
		usedCount++;
		if (usedCount > heads.length)
			rehash();
		else
			chain(entry);
	}

	inline function chain(entry:Int):Void {
		var chain = chainOf(columns[entry], rows[entry], layers[entry]);
		nexts[entry] = heads[chain];
		heads[chain] = entry;
	}

	// The chains doubled.
	function rehash():Void {
		heads = [for (_ in 0...heads.length * 2) -1];
		for (entry in 0...entries.length)
			if (entries[entry] != null)
				chain(entry);
	}

	// The cells' size chosen again from the colliders' mean smallest side: true when it changed enough that every collider was listed
	// again.
	function retune():Bool {
		var sum = 0., tall = 0.;
		for (i in 0...itemCount) {
			var shape = items[i].worldShape;
			sum += 2 * Math.min(shape.ax, Math.min(shape.ay, shape.az));
			tall += 2 * shape.ay;
		}
		var ideal = 2 * sum / itemCount;
		if (ideal < cellSize * 2 && ideal > cellSize / 2)
			return false;
		cellSize = ideal;
		cellTall = Math.max(ideal, 2 * tall / itemCount);
		for (chain in 0...heads.length)
			heads[chain] = -1;
		for (entry in 0...entries.length) {
			entries[entry] = null;
			nexts[entry] = entry - 1;
		}
		free = entries.length - 1;
		usedCount = 0;
		for (i in 0...wideCount)
			wide[i] = null;
		wideCount = 0;
		for (i in 0...itemCount)
			list(items[i]);
		return true;
	}
}
