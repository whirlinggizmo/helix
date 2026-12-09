package helix.gyre;

/** Represents a `for` loop's place in the values of a `BatchInts`. A loop over a `BatchInts` calls the iterator's inlined members,
	and the compiler retains the iterator's fields in locals. */
class BatchIntsIterator {
	final values:Array<Int>;
	final valueCount:Int;
	var index = 0;

	/** Creates an iterator over the first values of an array.

		@param values  The values.
		@param valueCount  The number of values read. */
	public inline function new(values:Array<Int>, valueCount:Int) {
		this.values = values;
		this.valueCount = valueCount;
	}

	/** Returns whether a value remains.

		@return  True while a value remains. */
	public inline function hasNext():Bool
		return index < valueCount;

	/** Returns the next value, and moves past the value.

		@return  The value. */
	public inline function next():Int
		return values[index++];
}
