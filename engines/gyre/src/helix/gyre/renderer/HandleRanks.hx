package helix.gyre.renderer;

/** The ranks of handles in the handles' order, 0 and up without gaps, retained between frames, by which a pass packs each part's order
	into one integer (`KeySort`). A handle is ranked when a sort first reads it, at its place among the ranked handles, and the handles
	after it move up a rank. A rank is read through the handle's slot, without a search. A handle whose slot another handle occupies was
	released, and its rank is recycled. When the ranks outgrow a key, those the sort didn't read are dropped (`drop`). A model's values'
	key is ranked as a handle. */
@:noCompletion
@:allow(helix.gyre)
class HandleRanks {
	// The ranked handles in order, a handle's rank its index, the sort that last read each rank, and their count.
	final handles:Array<Int> = [];
	final reads:Array<Int> = [];
	var count = 0;
	// By slot: the handle ranked there (0 when the slot is free), and its rank.
	final slotHandles:Array<Int> = [];
	final slotRanks:Array<Int> = [];
	// The sort reading the ranks, numbered by begin.
	var sortNumber = 0;
	// Whether a rank was added or dropped since it was last cleared, so the ranks read before are stale.
	var changed = false;

	function new() {}

	// A handle's slot: its slot in the resources' table, or a values' key less one.
	static inline function slotOf(handle:Int):Int
		return (handle - 1) & ResourceTable.INDEX_MASK;

	// A new sort reading the ranks.
	function begin():Void {
		sortNumber = (sortNumber + 1) & 0x3fffffff;
		changed = false;
	}

	// A handle's rank (a handle above 0), ranked at its first read.
	inline function rankOf(handle:Int):Int {
		var slot = slotOf(handle);
		var rank:Int;
		if (slot < slotHandles.length && slotHandles[slot] == handle) {
			rank = slotRanks[slot];
			reads[rank] = sortNumber;
		} else
			rank = add(handle);
		return rank;
	}

	// A handle ranked at its place: the handle its slot ranked before dropped, the handles after it moved up a rank.
	function add(handle:Int):Int {
		var slot = slotOf(handle);
		while (slotHandles.length <= slot) {
			slotHandles.push(0);
			slotRanks.push(0);
		}
		if (slotHandles[slot] != 0)
			remove(slotRanks[slot]);
		var low = 0, high = count;
		while (low < high) {
			var middle = (low + high) >> 1;
			if (handles[middle] < handle)
				low = middle + 1;
			else
				high = middle;
		}
		if (handles.length == count) {
			handles.push(0);
			reads.push(0);
		}
		var k = count;
		while (k > low) {
			handles[k] = handles[k - 1];
			reads[k] = reads[k - 1];
			k--;
		}
		handles[low] = handle;
		reads[low] = sortNumber;
		count++;
		slotHandles[slot] = handle;
		renumber(low);
		changed = true;
		return low;
	}

	// The handle at a rank dropped, the handles after it moved down a rank.
	function remove(rank:Int):Void {
		slotHandles[slotOf(handles[rank])] = 0;
		count--;
		for (k in rank...count) {
			handles[k] = handles[k + 1];
			reads[k] = reads[k + 1];
		}
		renumber(rank);
		changed = true;
	}

	// The slots' ranks written again from a rank.
	function renumber(from:Int):Void
		for (k in from...count)
			slotRanks[slotOf(handles[k])] = k;

	// The handles the current sort didn't read dropped, the others ranked again in order.
	function drop():Void {
		var kept = 0;
		for (k in 0...count) {
			var handle = handles[k];
			if (reads[k] == sortNumber) {
				handles[kept] = handle;
				reads[kept] = sortNumber;
				slotRanks[slotOf(handle)] = kept;
				kept++;
			} else
				slotHandles[slotOf(handle)] = 0;
		}
		if (kept != count)
			changed = true;
		count = kept;
	}
}
