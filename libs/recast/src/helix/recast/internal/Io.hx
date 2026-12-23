package helix.recast.internal;

/** Provides hr.h's bulk buffer on each target, by its float or int index. Natively it is pointers into the application's memory. In a
	page it is views of recast.wasm's memory, created again when the memory grows. */
#if cpp
@:cppInclude("hr.h")
#end
@:noCompletion
class Io {
	#if js
	static var buffer:js.lib.ArrayBuffer;
	static var floats:js.lib.Float32Array;
	static var ints:js.lib.Int32Array;
	static var base:Int;

	/** Ensures the buffer's capacity is at least `bytes`, and places the calls below at its start. */
	public static function open(bytes:Int):Void {
		var address:Int = js.Syntax.code("helixRecast.hr_bulk({0})", bytes);
		base = address >> 2;
		var current:js.lib.ArrayBuffer = js.Syntax.code("helixRecast.memory.buffer");
		if (current != buffer) {
			buffer = current;
			floats = new js.lib.Float32Array(current);
			ints = new js.lib.Int32Array(current);
		}
	}

	public static inline function getFloat(index:Int):Float
		return floats[base + index];

	public static inline function setFloat(index:Int, value:Float):Void
		floats[base + index] = value;

	public static inline function setInt(index:Int, value:Int):Void
		ints[base + index] = value;
	#elseif cpp
	static var floats:cpp.Pointer<cpp.Float32>;
	static var ints:cpp.Pointer<cpp.Int32>;

	/** Ensures the buffer's capacity is at least `bytes`, and places the calls below at its start. */
	public static function open(bytes:Int):Void {
		var f:cpp.RawPointer<cpp.Float32> = untyped __cpp__("(float *)hr_bulk({0})", bytes);
		var i:cpp.RawPointer<cpp.Int32> = untyped __cpp__("(int32_t *)hr_bulk({0})", bytes);
		floats = cpp.Pointer.fromRaw(f);
		ints = cpp.Pointer.fromRaw(i);
	}

	public static inline function getFloat(index:Int):Float
		return floats[index];

	public static inline function setFloat(index:Int, value:Float):Void
		floats[index] = value;

	public static inline function setInt(index:Int, value:Int):Void
		ints[index] = value;
	#end
}
