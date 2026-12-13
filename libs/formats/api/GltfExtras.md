# GltfExtras

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfExtras.hx`](../src/helix/formats/gltf/GltfExtras.hx), `import helix.formats.gltf.GltfExtras;`

Represents the custom properties of a glTF node, mesh or material, its `extras` object: each a name and a JSON value, read by name. Blender writes an object's custom properties to its node's extras, a mesh's to its mesh's and a material's to its material's.

`raw` is the extras as the file has them, for an application that reads them its own way: the text itself when they're text, as the glTF format allows extras of any kind.

A value is text, a number, true or false, an array of numbers, or an object of properties of its own (`getMembers`). Each `get` call accepts a fallback, returned for a name the properties don't have or a value of another kind. A number is read as true or false too (not zero is true), as older exporters write a boolean property as 0 or 1.

```haxe
var speed = node.extras.getFloat("speed", 1);
var hidden = !node.extras.getBool("visible", true);
```

```haxe
static final empty(default, null):GltfExtras
var names(get, never):haxe.ds.ReadOnlyArray<String>
final raw:String
function hasProperty(name:String):Bool
function getString(name:String, ?fallback:String = ""):String
function getFloat(name:String, ?fallback:Float = 0.):Float
function getInt(name:String, ?fallback:Int = 0):Int
function getBool(name:String, ?fallback:Bool = false):Bool
function getFloats(name:String, ?out:Array<Float>):Array<Float>
function getMembers(name:String):Null<GltfExtras>
```

- `empty`: Gets a set without any properties, shared by each node, mesh and material without extras, and by a model's parts that aren't glTF's.
- `names`: Gets the properties' names, in the order of their text.
- `raw`: Gets the extras as the file has them: the text itself when they're text, or their JSON otherwise (its values the file's, its spacing, key order and number formatting written again). Empty when the file doesn't have extras.
- `hasProperty`: Returns whether the properties contain a name.
  - `name`: The property's name.
  - returns: True when a property has the name.
- `getString`: Returns a text property's value.
  - `name`: The property's name.
  - `fallback`: The value for a name the properties don't have, or a value that isn't text.
  - returns: The text.
- `getFloat`: Returns a number property's value: true is 1 and false 0.
  - `name`: The property's name.
  - `fallback`: The value for a name the properties don't have, or a value that isn't a number, true or false.
  - returns: The number.
- `getInt`: Returns a number property's value as a whole number, its fraction dropped: true is 1 and false 0.
  - `name`: The property's name.
  - `fallback`: The value for a name the properties don't have, or a value that isn't a number, true or false.
  - returns: The whole number.
- `getBool`: Returns a true or false property's value: a number is true when it isn't zero.
  - `name`: The property's name.
  - `fallback`: The value for a name the properties don't have, or a value that isn't true, false or a number.
  - returns: The value.
- `getFloats`: Returns an array property's numbers, such as a vector or a color property's. A value that isn't an array of numbers returns an empty array.
  - `name`: The property's name.
  - `out`: The array to write the numbers to, its length set to theirs; a new one when omitted.
  - returns: The numbers: `out` when provided.
- `getMembers`: Returns an object property's members, each a property of its own.
  - `name`: The property's name.
  - returns: Its members, or null for a name the properties don't have or a value that isn't an object.
