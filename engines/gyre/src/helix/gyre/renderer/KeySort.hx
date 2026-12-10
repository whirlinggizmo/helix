package helix.gyre.renderer;

/** A stable sort of indices by an integer key each, without comparing them: a short range by insertion, a long one by its keys' bytes
	from the least (a radix sort), a byte every key shares skipped. A pass writes each index's key into `keys` at the index's position.
	The scratch is retained, so a sort doesn't allocate once it has grown. */
@:noCompletion
@:allow(helix.gyre)
class KeySort {
	// The ranges sorted by insertion: shorter than this.
	static inline final SHORT = 16;
	// The most bits a key has, so the keys stay 0 or more on every target. Lowered by the tests, to reach the comparisons.
	static var keyBits = 31;

	// The keys by position, written by a pass; and the keys and indices the radix sort moves through, and its count of each byte.
	final keys:Array<Int> = [];
	final scratchKeys:Array<Int> = [];
	final scratchIndices:Array<Int> = [];
	final digits:Array<Int> = [for (_ in 0...256) 0];

	function new() {}

	// The bits that number count values, 0 to count less one: 0 for one value.
	static inline function bitsFor(count:Int):Int {
		var bits = 0;
		while ((count - 1) >> bits > 0)
			bits++;
		return bits;
	}

	// The keys and the scratch grown to a count.
	function fit(count:Int):Void {
		if (keys.length < count) {
			keys.resize(count);
			scratchKeys.resize(count);
			scratchIndices.resize(count);
		}
	}

	// The indices from 0 to count (excluded) sorted by their keys, each of bits bits.
	function sort(indices:Array<Int>, count:Int, bits:Int):Void {
		if (count < 2)
			return;
		if (count < SHORT) {
			for (i in 1...count) {
				var key = keys[i], index = indices[i], j = i;
				while (j > 0 && key < keys[j - 1]) {
					keys[j] = keys[j - 1];
					indices[j] = indices[j - 1];
					j--;
				}
				keys[j] = key;
				indices[j] = index;
			}
			return;
		}
		var fromKeys = keys,
			fromIndices = indices,
			toKeys = scratchKeys,
			toIndices = scratchIndices;
		var shift = 0;
		while (shift < bits) {
			for (d in 0...256)
				digits[d] = 0;
			for (i in 0...count)
				digits[(fromKeys[i] >> shift) & 255]++;
			if (digits[(fromKeys[0] >> shift) & 255] != count) {
				var sum = 0;
				for (d in 0...256) {
					var n = digits[d];
					digits[d] = sum;
					sum += n;
				}
				for (i in 0...count) {
					var key = fromKeys[i];
					var at = digits[(key >> shift) & 255]++;
					toKeys[at] = key;
					toIndices[at] = fromIndices[i];
				}
				var swapKeys = fromKeys, swapIndices = fromIndices;
				fromKeys = toKeys;
				fromIndices = toIndices;
				toKeys = swapKeys;
				toIndices = swapIndices;
			}
			shift += 8;
		}
		if (fromIndices != indices)
			for (i in 0...count)
				indices[i] = fromIndices[i];
	}
}
