# TiledProperties

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/tiled/TiledProperties.hx`](../src/helix/formats/tiled/TiledProperties.hx), `import helix.formats.tiled.TiledProperties;`

Represents the custom properties of a Tiled map, tileset, tile, layer or object: each a name, Tiled's type and a value, read by name.

The types are Tiled's: `string`, `int`, `float`, `bool`, `color`, `file`, `object` (another object's id) and `class` (members of their own, `getMembers`). An enum property is a `string` or an `int` whose `getPropertyType` is the enum's name. A `file`'s path is resolved against the directory of the file the property is in. A class's members are typed by their JSON values, as the map file doesn't state their types: a number is a `float`, text a `string`, true or false a `bool`, and an object a `class`.

Each `get` call accepts a fallback, returned for a name the properties don't have or a value of another kind.

```haxe
var speed = layer.properties.getFloat("speed", 1);
var door = object.properties.getInt("target");
```

```haxe
var names(get, never):haxe.ds.ReadOnlyArray<String>
function hasProperty(name:String):Bool
function getType(name:String):String
function getPropertyType(name:String):String
function getString(name:String, ?fallback:String = ""):String
function getInt(name:String, ?fallback:Int = 0):Int
function getFloat(name:String, ?fallback:Float = 0.):Float
function getBool(name:String, ?fallback:Bool = false):Bool
function getColor(name:String, ?fallback:Int = 0):Int
function getMembers(name:String):Null<TiledProperties>
```

- `names`: Gets the properties' names, in the file's order.
- `hasProperty`: Returns whether the properties contain a name.
  - `name`: The property's name.
  - returns: True when a property has the name.
- `getType`: Returns a property's type, as Tiled writes it: `string`, `int`, `float`, `bool`, `color`, `file`, `object` or `class`.
  - `name`: The property's name.
  - returns: The type, or "" for a name the properties don't contain.
- `getPropertyType`: Returns the name of a property's custom type: an enum's or a class's, as Tiled's project names it.
  - `name`: The property's name.
  - returns: The custom type's name, or "" for a property of a plain type or a name the properties don't contain.
- `getString`: Returns a property's value as text: a `string`'s, a `file`'s resolved path, a `color` as written, and a number or a `bool` written out.
  - `name`: The property's name.
  - `fallback`: The text returned for a name the properties don't contain or a `class`.
  - returns: The text.
- `getInt`: Returns a property's value as a whole number: an `int`'s, an `object`'s id, a `float`'s whole part, or 1 or 0 for a `bool`.
  - `name`: The property's name.
  - `fallback`: The number returned for a name the properties don't contain or a value that isn't a number.
  - returns: The number.
- `getFloat`: Returns a property's value as a number: an `int`'s, a `float`'s or an `object`'s id.
  - `name`: The property's name.
  - `fallback`: The number returned for a name the properties don't contain or a value that isn't a number.
  - returns: The number.
- `getBool`: Returns a `bool` property's value.
  - `name`: The property's name.
  - `fallback`: The value returned for a name the properties don't contain or a property of another type.
  - returns: The value.
- `getColor`: Returns a `color` property's value as 0xAARRGGBB: `#RRGGBB` is opaque.
  - `name`: The property's name.
  - `fallback`: The color returned for a name the properties don't contain, a property of another type or a color left empty.
  - returns: The color.
- `getMembers`: Returns a `class` property's members, each a property of its own.
  - `name`: The property's name.
  - returns: The members, or null for a name the properties don't contain or a property of another type.
