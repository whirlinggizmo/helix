package helix.gyre;

/** Represents an array of a batch's values in floats, such as `UiImageBatch.positions`, written in place.

	A value is read and written by its index, as an `Array<Float>`'s is. A write is marked on the array, and the batch's quads are
	written to the GPU at the batch's next draw. The length grows with the batch's `quadCount` and shrinks at its `trim`. */
@:allow(helix.gyre.UiImageBatch)
abstract BatchFloats(BatchFloatValues) {
	inline function new(values:Array<Float>)
		this = new BatchFloatValues(values);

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
}

/** Represents the values of a `BatchFloats` and the mark a write sets, in one object, so a write stores the value and the mark through one
	reference. */
private class BatchFloatValues {
	/** Gets or sets the values. */
	public var values:Array<Float>;

	/** Gets or sets a value indicating whether a value was written since the batch last cleared the mark. */
	public var changed = false;

	/** Creates the values, unmarked.

		@param values  The values. */
	public function new(values:Array<Float>)
		this.values = values;
}
