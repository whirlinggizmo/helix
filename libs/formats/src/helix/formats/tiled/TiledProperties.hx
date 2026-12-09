package helix.formats.tiled;

import haxe.ds.ReadOnlyArray;

/** Represents the custom properties of a Tiled map, tileset, tile, layer or object: each a name, Tiled's type and a value, read by name.

	The types are Tiled's: `string`, `int`, `float`, `bool`, `color`, `file`, `object` (another object's id) and `class` (members of
	their own, `getMembers`). An enum property is a `string` or an `int` whose `getPropertyType` is the enum's name. A `file`'s path is
	resolved against the directory of the file the property is in. A class's members are typed by their JSON values, as the map file
	doesn't state their types: a number is a `float`, text a `string`, true or false a `bool`, and an object a `class`.

	Each `get` call accepts a fallback, returned for a name the properties don't have or a value of another kind.

	```haxe
	var speed = layer.properties.getFloat("speed", 1);
	var door = object.properties.getInt("target");
	``` */
class TiledProperties {
	/** Gets the properties' names, in the file's order. */
	public var names(get, never):ReadOnlyArray<String>;

	final keys:Array<String> = [];
	final types:Array<String> = [];
	final propertyTypes:Array<String> = [];
	final texts:Array<String> = [];
	final numbers:Array<Float> = [];
	final members:Array<Null<TiledProperties>> = [];

	// Reads Tiled's list of properties ([{name, type, propertytype, value}]), a file property resolved against a directory; an absent
	// list is empty.

	@:allow(helix.formats.tiled)
	function new(list:Array<Dynamic>, directory:String) {
		for (entry in list) {
			if (!TiledJson.isRecord(entry))
				throw 'a property isn\'t an object';
			var name = TiledJson.text(entry, "name");
			var type = TiledJson.text(entry, "type", "string");
			var value:Dynamic = TiledJson.field(entry, "value");
			var text = "", number = 0., inner:Null<TiledProperties> = null;
			switch type {
				case "string":
					text = value == null ? "" : TiledJson.text(entry, "value");
				case "file":
					text = value == null ? "" : TiledJson.resolve(directory, TiledJson.text(entry, "value"));
				case "color":
					text = value == null ? "" : TiledJson.text(entry, "value");
					number = text == "" ? 0 : TiledJson.parseColor(text, name);
				case "int" | "object":
					number = TiledJson.whole(entry, "value");
				case "float":
					number = TiledJson.number(entry, "value");
				case "bool":
					number = TiledJson.flag(entry, "value", false) ? 1 : 0;
				case "class":
					inner = value == null ? EMPTY : classMembers(value, name, directory);
				case other:
					throw 'property $name\'s type $other isn\'t one of Tiled\'s';
			}
			add(name, type, TiledJson.text(entry, "propertytype"), text, number, inner);
		}
	}

	// An empty set of properties, shared by what doesn't have any.
	@:allow(helix.formats.tiled)
	static final EMPTY = new TiledProperties([], "");

	// Reads properties, or the shared empty set when the field isn't there.

	@:allow(helix.formats.tiled)
	static function read(object:Dynamic, directory:String):TiledProperties {
		var list = TiledJson.list(object, "properties");
		return list.length == 0 ? EMPTY : new TiledProperties(list, directory);
	}

	// A class property's members, typed by their JSON values.
	static function classMembers(value:Dynamic, name:String, directory:String):TiledProperties {
		if (!TiledJson.isRecord(value))
			throw 'property $name\'s value isn\'t an object of members';
		var made = new TiledProperties([], directory);
		var fields = Reflect.fields(value);
		fields.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
		for (member in fields) {
			var v:Dynamic = Reflect.field(value, member);
			if (Std.isOfType(v, Bool))
				made.add(member, "bool", "", "", v ? 1 : 0, null);
			else if (Std.isOfType(v, Float))
				made.add(member, "float", "", "", (v : Float), null);
			else if (Std.isOfType(v, String))
				made.add(member, "string", "", v, 0, null);
			else if (TiledJson.isRecord(v))
				made.add(member, "class", "", "", 0, classMembers(v, '$name.$member', directory));
			else
				throw 'property $name\'s member $member isn\'t a number, text, true or false, or an object';
		}
		return made;
	}

	function add(name:String, type:String, propertyType:String, text:String, number:Float, inner:Null<TiledProperties>):Void {
		keys.push(name);
		types.push(type);
		propertyTypes.push(propertyType);
		texts.push(text);
		numbers.push(number);
		members.push(inner);
	}

	function get_names():ReadOnlyArray<String>
		return keys;

	/** Returns whether the properties contain a name.

		@param name  The property's name.
		@return  True when a property has the name. */
	public function hasProperty(name:String):Bool
		return keys.indexOf(name) >= 0;

	/** Returns a property's type, as Tiled writes it: `string`, `int`, `float`, `bool`, `color`, `file`, `object` or `class`.

		@param name  The property's name.
		@return  The type, or "" for a name the properties don't contain. */
	public function getType(name:String):String {
		var i = keys.indexOf(name);
		return i < 0 ? "" : types[i];
	}

	/** Returns the name of a property's custom type: an enum's or a class's, as Tiled's project names it.

		@param name  The property's name.
		@return  The custom type's name, or "" for a property of a plain type or a name the properties don't contain. */
	public function getPropertyType(name:String):String {
		var i = keys.indexOf(name);
		return i < 0 ? "" : propertyTypes[i];
	}

	/** Returns a property's value as text: a `string`'s, a `file`'s resolved path, a `color` as written, and a number or a `bool` written
		out.

		@param name  The property's name.
		@param fallback  The text returned for a name the properties don't contain or a `class`.
		@return  The text. */
	public function getString(name:String, fallback = ""):String {
		var i = keys.indexOf(name);
		if (i < 0)
			return fallback;
		return switch types[i] {
			case "string" | "file" | "color": texts[i];
			case "bool": numbers[i] != 0 ? "true" : "false";
			case "int" | "object": Std.string(Std.int(numbers[i]));
			case "float": Std.string(numbers[i]);
			case _: fallback;
		}
	}

	/** Returns a property's value as a whole number: an `int`'s, an `object`'s id, a `float`'s whole part, or 1 or 0 for a `bool`.

		@param name  The property's name.
		@param fallback  The number returned for a name the properties don't contain or a value that isn't a number.
		@return  The number. */
	public function getInt(name:String, fallback = 0):Int {
		var i = keys.indexOf(name);
		if (i < 0)
			return fallback;
		return switch types[i] {
			case "int" | "object" | "bool": Std.int(numbers[i]);
			case "float": Std.int(numbers[i]);
			case _: fallback;
		}
	}

	/** Returns a property's value as a number: an `int`'s, a `float`'s or an `object`'s id.

		@param name  The property's name.
		@param fallback  The number returned for a name the properties don't contain or a value that isn't a number.
		@return  The number. */
	public function getFloat(name:String, fallback = 0.):Float {
		var i = keys.indexOf(name);
		if (i < 0)
			return fallback;
		return switch types[i] {
			case "int" | "object" | "float": numbers[i];
			case _: fallback;
		}
	}

	/** Returns a `bool` property's value.

		@param name  The property's name.
		@param fallback  The value returned for a name the properties don't contain or a property of another type.
		@return  The value. */
	public function getBool(name:String, fallback = false):Bool {
		var i = keys.indexOf(name);
		return i < 0 || types[i] != "bool" ? fallback : numbers[i] != 0;
	}

	/** Returns a `color` property's value as 0xAARRGGBB: `#RRGGBB` is opaque.

		@param name  The property's name.
		@param fallback  The color returned for a name the properties don't contain, a property of another type or a color left empty.
		@return  The color. */
	public function getColor(name:String, fallback = 0):Int {
		var i = keys.indexOf(name);
		return i < 0 || types[i] != "color" || texts[i] == "" ? fallback : Std.int(numbers[i]);
	}

	/** Returns a `class` property's members, each a property of its own.

		@param name  The property's name.
		@return  The members, or null for a name the properties don't contain or a property of another type. */
	public function getMembers(name:String):Null<TiledProperties> {
		var i = keys.indexOf(name);
		return i < 0 ? null : members[i];
	}
}
