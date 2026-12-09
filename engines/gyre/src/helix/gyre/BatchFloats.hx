package helix.gyre;

/** Represents an array of a batch's values in floats, such as `UiImageBatch.positions`, read and written by index.

	An application sets the batch's `quadCount`, then reads and writes each quad's values by index, as an `Array<Float>`'s are. The
	batch notices the writes, and writes its quads to the GPU at its next draw. A `for` loop reads the values of the batch's quads.

	The length is the number of values the batch has room for. The length grows with the batch's `quadCount` and shrinks at its
	`trim`. */
@:allow(helix.gyre.renderer.BatchQuads)
abstract BatchFloats(BatchFloatValues) {
	inline function new(values:Array<Float>, perQuad:Int)
		this = new BatchFloatValues(values, perQuad);

	/** Gets the number of values: the quads the batch has room for, times the values of a quad. */
	public var length(get, never):Int;

	/** Returns the value at an index.

		@param index  The value's index, 0 to `length` less one.
		@return  The value. */
	@:arrayAccess public inline function get(index:Int):Float
		return this.values[index];

	/** Sets the value at an index, and marks the array written.

		@param index  The value's index, 0 to `length` less one.
		@param value  The value.
		@return  The value. */
	@:arrayAccess public inline function set(index:Int, value:Float):Float {
		this.changed = true;
		return this.values[index] = value;
	}

	/** Returns an iterator over the values of the batch's quads, first to last, for a `for` loop.

		The values past the batch's `quadCount` are left out. A `for` loop over the array is compiled to a loop over the indices, without
		an iterator object.

		@return  The iterator. */
	public inline function iterator():BatchFloatsIterator
		return new BatchFloatsIterator(this.values, this.inUse);

	/** Sets every value of the batch's quads to a value, and marks the array written. The values past the batch's `quadCount` are
		unchanged.

		@param value  The value. */
	public function fill(value:Float):Void {
		var values = this.values;
		for (i in 0...this.inUse)
			values[i] = value;
		this.changed = true;
	}

	/** Copies values from the start of an array into the array at an index, and marks the array written.

		@param source  The values to copy.
		@param start  The index of the first value written, 0 or more.
		@param count  The number of values copied, 0 or more.
		@return  False when `start` and `count` reach outside the values of the batch's quads, or when `count` is more than the source's
			length. In that case the array is unchanged. */
	public function copyFrom(source:Array<Float>, start:Int, count:Int):Bool {
		if (start < 0 || count < 0 || start + count > this.inUse || count > source.length)
			return false;
		var values = this.values;
		for (i in 0...count)
			values[start + i] = source[i];
		this.changed = true;
		return true;
	}

	inline function get_length():Int
		return this.values.length;

	// The values, which the batch replaces when its capacity changes.
	var values(get, set):Array<Float>;

	inline function get_values():Array<Float>
		return this.values;

	inline function set_values(value:Array<Float>):Array<Float>
		return this.values = value;

	// Whether a value was written since the batch last cleared the mark.
	var changed(get, set):Bool;

	inline function get_changed():Bool
		return this.changed;

	inline function set_changed(value:Bool):Bool
		return this.changed = value;

	// The values of a quad.
	var perQuad(get, never):Int;

	inline function get_perQuad():Int
		return this.perQuad;

	// The values of the batch's quads, which the batch sets with its count.
	var inUse(get, set):Int;

	inline function get_inUse():Int
		return this.inUse;

	inline function set_inUse(value:Int):Int
		return this.inUse = value;
}

/** Represents the values of a `BatchFloats` and the mark a write sets, in one object, so a write stores the value and the mark through one
	reference. */
private class BatchFloatValues {
	/** Gets or sets the values. */
	public var values:Array<Float>;

	/** Gets or sets a value indicating whether a value was written since the batch last cleared the mark. */
	public var changed = false;

	/** Gets the number of values of a quad. */
	public final perQuad:Int;

	/** Gets or sets the number of values of the batch's quads. */
	public var inUse = 0;

	/** Creates the values, unmarked.

		@param values  The values.
		@param perQuad  The number of values of a quad. */
	public function new(values:Array<Float>, perQuad:Int) {
		this.values = values;
		this.perQuad = perQuad;
	}
}
