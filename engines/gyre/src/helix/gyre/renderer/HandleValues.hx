package helix.gyre.renderer;

/** Integers retained by a resource's handle, such as the GPU copy of each image: each in its handle's slot of the resource table, with
	the handle it is for, so a read doesn't box its value natively, as `Map<Int, Int>.get` does. 0 is a missing value. */
@:noCompletion
@:allow(helix.gyre)
class HandleValues {
	// The handle each slot's value is for, and the value, by slot.
	final handles:Array<Int> = [];
	final values:Array<Int> = [];

	function new() {}

	// The value of a handle, or 0 when it doesn't have one.
	function get(handle:Int):Int {
		var slot = ResourceTable.slotOf(handle);
		return slot >= 0 && slot < handles.length && handles[slot] == handle ? values[slot] : 0;
	}

	// The value of a handle set, replacing another handle's in its slot.
	function set(handle:Int, value:Int):Void {
		var slot = ResourceTable.slotOf(handle);
		while (handles.length <= slot) {
			handles.push(0);
			values.push(0);
		}
		handles[slot] = handle;
		values[slot] = value;
	}

	// The value of a handle removed; returns it, or 0 when it didn't have one.
	function remove(handle:Int):Int {
		var value = get(handle);
		if (value != 0) {
			var slot = ResourceTable.slotOf(handle);
			handles[slot] = 0;
			values[slot] = 0;
		}
		return value;
	}

	// Every value removed.
	function clear():Void {
		handles.resize(0);
		values.resize(0);
	}
}
