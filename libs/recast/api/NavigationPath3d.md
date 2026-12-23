# NavigationPath3d

[Back to the library](README.md)

*class* in [`libs/recast/src/helix/recast/NavigationPath3d.hx`](../src/helix/recast/NavigationPath3d.hx), `import helix.recast.NavigationPath3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a path along the ground: the places it turns at, its start first and its end last. A body that walks straight from each to the next follows it.

One path is written again by each search, so searching doesn't allocate.

```haxe
function new()
var cornerCount(default, null):Int
var isPartial(default, null):Bool
function getCorner(cornerIndex:Int, ?out:Vector3):Vector3
function copyFrom(other:NavigationPath3d):Void
function makeEmpty():Void
```

- `new`: Creates a path without any corners.
- `cornerCount`: Gets how many corners the path has, its start and its end included. 0 without a path.
- `isPartial`: Gets a value indicating whether the path leads only part of the way, to the reachable place nearest the end, as the end can't be reached. False when it leads to the end requested, or to the nearest ground when the end isn't on it.
- `getCorner`: Copies a corner's place, in world units. Its height is the ground's to within about a sixth of the body's radius.
  - `cornerIndex`: The corner, from 0 to `cornerCount` less one. Another throws.
  - `out`: Optional. The place to write; a new one when omitted.
  - returns: The place.
- `copyFrom`: Copies another path into this one.
  - `other`: The path.
- `makeEmpty`: Removes the corners.
