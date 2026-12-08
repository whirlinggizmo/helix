package helix.gyre.renderer;

/** A stable sort of a range of indices, in place, by an order a subclass states (`before`). Each comparison is a typed call, and the
	sort's scratch is retained, so a sort doesn't allocate once its scratch has grown: `haxe.ds.ArraySort` calls a function value, which
	boxes its integers natively, and wraps an `Array<Int>` in a dynamic array for each call. A short range is sorted by insertion, a long
	one merged from the bottom up. */
@:noCompletion
@:allow(helix.gyre)
class IndexSort {
	// The ranges sorted by insertion: shorter than this.
	static inline final SHORT = 12;

	// The indices a merge moves through.
	final scratch:Array<Int> = [];

	function new() {}

	// Whether index a sorts before index b. Equal indices retain their order.
	function before(a:Int, b:Int):Bool
		return a < b;

	// The indices from first to last (excluded) sorted.
	function sort(indices:Array<Int>, first:Int, last:Int):Void {
		var count = last - first;
		if (count < 2)
			return;
		if (count < SHORT) {
			insert(indices, first, last);
			return;
		}
		if (scratch.length < count)
			scratch.resize(count);
		// Runs of SHORT sorted by insertion, then merged pairwise into the scratch and back, each pass doubling the runs.
		var run = first;
		while (run < last) {
			var end = run + SHORT < last ? run + SHORT : last;
			insert(indices, run, end);
			run = end;
		}
		var from = indices, to = scratch, fromAt = first, toAt = 0;
		var width = SHORT;
		while (width < count) {
			var start = 0;
			while (start < count) {
				var middle = start + width < count ? start + width : count;
				var end = start + width * 2 < count ? start + width * 2 : count;
				var i = start, j = middle, k = start;
				while (i < middle && j < end) {
					var a = from[fromAt + i], b = from[fromAt + j];
					if (before(b, a)) {
						to[toAt + k++] = b;
						j++;
					} else {
						to[toAt + k++] = a;
						i++;
					}
				}
				while (i < middle)
					to[toAt + k++] = from[fromAt + i++];
				while (j < end)
					to[toAt + k++] = from[fromAt + j++];
				start = end;
			}
			var swap = from, swapAt = fromAt;
			from = to;
			fromAt = toAt;
			to = swap;
			toAt = swapAt;
			width *= 2;
		}
		if (from != indices)
			for (i in 0...count)
				indices[first + i] = from[fromAt + i];
	}

	// The indices from first to last (excluded) sorted by insertion.
	function insert(indices:Array<Int>, first:Int, last:Int):Void
		for (i in first + 1...last) {
			var moved = indices[i], j = i;
			while (j > first && before(moved, indices[j - 1])) {
				indices[j] = indices[j - 1];
				j--;
			}
			indices[j] = moved;
		}
}
