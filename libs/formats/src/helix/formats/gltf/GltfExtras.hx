package helix.formats.gltf;

import haxe.ds.ReadOnlyArray;

/** Represents the custom properties of a glTF node, mesh or material, its `extras` object: each a name and a JSON value, read by name.
	Blender writes an object's custom properties to its node's extras, a mesh's to its mesh's and a material's to its material's.

	`raw` is the extras as the file has them, for an application that reads them its own way: the text itself when they're text, as the
	glTF format allows extras of any kind.

	A value is text, a number, true or false, an array of numbers, or an object of properties of its own (`getMembers`). Each `get`
	call accepts a fallback, returned for a name the properties don't have or a value of another kind. A number is read as true or false
	too (not zero is true), as older exporters write a boolean property as 0 or 1.

	```haxe
	var speed = node.extras.getFloat("speed", 1);
	var hidden = !node.extras.getBool("visible", true);
	``` */
class GltfExtras {
	/** Gets the properties' names, in the order of their text. */
	public var names(get, never):ReadOnlyArray<String>;

	/** Gets the extras as the file has them: the text itself when they're text, or their JSON otherwise (its values the file's, its
		spacing, key order and number formatting written again). Empty when the file doesn't have extras. */
	public final raw:String;

	final keys:Array<String> = [];
	final values:Array<Dynamic> = [];

	/** Gets a set without any properties, shared by each node, mesh and material without extras, and by a model's parts that aren't
		glTF's. */
	public static final empty = new GltfExtras(null);

	// Reads an extras value: an object's fields sorted by name; a value that isn't an object doesn't have properties.
	function new(object:Dynamic) {
		raw = object == null ? "" : Std.isOfType(object, String) ? object : haxe.Json.stringify(object);
		if (!isRecord(object))
			return;
		var fields = Reflect.fields(object);
		fields.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
		for (name in fields) {
			keys.push(name);
			values.push(Reflect.field(object, name));
		}
	}

	// Reads the extras of a glTF object, or the shared empty set when it doesn't have them.

	@:allow(helix.formats.gltf)
	static function read(object:Dynamic):GltfExtras {
		var extras:Dynamic = object == null ? null : Reflect.field(object, "extras");
		return extras == null ? empty : new GltfExtras(extras);
	}

	// Whether a JSON value is an object of fields.
	static function isRecord(value:Dynamic):Bool
		return value != null && Reflect.isObject(value) && !Std.isOfType(value, String) && !Std.isOfType(value, Array);

	function get_names():ReadOnlyArray<String>
		return keys;

	// A property's value, or null for a name the properties don't have.
	function value(name:String):Dynamic {
		var i = keys.indexOf(name);
		return i < 0 ? null : values[i];
	}

	/** Returns whether the properties contain a name.

		@param name  The property's name.
		@return  True when a property has the name. */
	public function hasProperty(name:String):Bool
		return keys.indexOf(name) >= 0;

	/** Returns a text property's value.

		@param name  The property's name.
		@param fallback  The value for a name the properties don't have, or a value that isn't text.
		@return  The text. */
	public function getString(name:String, fallback = ""):String {
		var v:Dynamic = value(name);
		return Std.isOfType(v, String) ? v : fallback;
	}

	/** Returns a number property's value: true is 1 and false 0.

		@param name  The property's name.
		@param fallback  The value for a name the properties don't have, or a value that isn't a number, true or false.
		@return  The number. */
	public function getFloat(name:String, fallback = 0.):Float {
		var v:Dynamic = value(name);
		return Std.isOfType(v, Bool) ? (v ? 1 : 0) : Std.isOfType(v, Float) ? (v : Float) : fallback;
	}

	/** Returns a number property's value as a whole number, its fraction dropped: true is 1 and false 0.

		@param name  The property's name.
		@param fallback  The value for a name the properties don't have, or a value that isn't a number, true or false.
		@return  The whole number. */
	public function getInt(name:String, fallback = 0):Int {
		var v:Dynamic = value(name);
		return Std.isOfType(v, Bool) ? (v ? 1 : 0) : Std.isOfType(v, Float) ? Std.int((v : Float)) : fallback;
	}

	/** Returns a true or false property's value: a number is true when it isn't zero.

		@param name  The property's name.
		@param fallback  The value for a name the properties don't have, or a value that isn't true, false or a number.
		@return  The value. */
	public function getBool(name:String, fallback = false):Bool {
		var v:Dynamic = value(name);
		return Std.isOfType(v, Bool) ? v : Std.isOfType(v, Float) ? (v : Float) != 0 : fallback;
	}

	/** Returns an array property's numbers, such as a vector or a color property's. A value that isn't an array of numbers returns an
		empty array.

		@param name  The property's name.
		@param out  The array to write the numbers to, its length set to theirs; a new one when omitted.
		@return  The numbers: `out` when provided. */
	public function getFloats(name:String, ?out:Array<Float>):Array<Float> {
		if (out == null)
			out = [];
		out.resize(0);
		var v:Dynamic = value(name);
		if (!Std.isOfType(v, Array))
			return out;
		var list:Array<Dynamic> = v;
		for (x in list) {
			if (!Std.isOfType(x, Float)) {
				out.resize(0);
				return out;
			}
			out.push((x : Float));
		}
		return out;
	}

	/** Returns an object property's members, each a property of its own.

		@param name  The property's name.
		@return  Its members, or null for a name the properties don't have or a value that isn't an object. */
	public function getMembers(name:String):Null<GltfExtras> {
		var v:Dynamic = value(name);
		return isRecord(v) ? new GltfExtras(v) : null;
	}
}
