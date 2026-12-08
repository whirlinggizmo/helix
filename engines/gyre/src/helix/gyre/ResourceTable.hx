package helix.gyre;

/** The table every `ResourceHandle` reads: each slot's entry and the generation of its next handle. One table is shared by every
	`Resources`, as a handle is an integer that doesn't name its registry. */
@:noCompletion
@:allow(helix.gyre)
class ResourceTable {
	// A handle is its slot plus one in the low bits, and the slot's generation above, so 0 is never a resource's handle and the handle
	// stays positive.
	static inline final INDEX_BITS = 20;
	static inline final INDEX_MASK = (1 << INDEX_BITS) - 1;
	static inline final GENERATION_MASK = (1 << 11) - 1;

	static final entries:Array<Null<ResourceEntry>> = [];
	static final generations:Array<Int> = [];
	static final freeSlots:Array<Int> = [];

	// A slot for an entry, and the entry's handle.
	static function allocate(entry:ResourceEntry):Int {
		// Typed Int: a pop is Null<Int>, which hxcpp boxes.
		var slot:Int = freeSlots.length > 0 ? (freeSlots.pop() : Int) : entries.length;
		if (slot == entries.length) {
			if (slot >= INDEX_MASK)
				throw 'resources: more than ${INDEX_MASK} resources are retained at once';
			entries.push(null);
			generations.push(0);
		}
		entries[slot] = entry;
		entry.handle = (generations[slot] << INDEX_BITS) | (slot + 1);
		return entry.handle;
	}

	// The slot freed and its generation moved, so the handle doesn't refer to the slot's next entry.
	static function free(entry:ResourceEntry):Void {
		var slot = (entry.handle & INDEX_MASK) - 1;
		entries[slot] = null;
		generations[slot] = (generations[slot] + 1) & GENERATION_MASK;
		freeSlots.push(slot);
		entry.released = true;
	}

	// The slot of a handle other than 0.
	static inline function slotOf(handle:Int):Int
		return (handle & INDEX_MASK) - 1;

	// Whether a handle other than 0 refers to a released resource.
	static function isReleased(handle:Int):Bool {
		if (handle == 0)
			return false;
		var slot = (handle & INDEX_MASK) - 1;
		var entry = slot >= 0 && slot < entries.length ? entries[slot] : null;
		return entry == null || entry.handle != handle;
	}

	// The entry a handle refers to, or null for 0. A released resource's handle is refused.
	static function entryOf(handle:Int):Null<ResourceEntry> {
		if (handle == 0)
			return null;
		var slot = (handle & INDEX_MASK) - 1;
		var entry = slot >= 0 && slot < entries.length ? entries[slot] : null;
		if (entry == null || entry.handle != handle)
			throw 'resources: handle $handle refers to a released resource';
		return entry;
	}
}
