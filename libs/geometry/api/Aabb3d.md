# Aabb3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Aabb3d.hx`](../src/helix/geometry/Aabb3d.hx), `import helix.geometry.Aabb3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents an axis-aligned box in 3 dimensions: its least and greatest coordinate on each axis.

A new box is empty (its least coordinates past its greatest), so expanding it by a first point sets it to that point. `set`, `copyFrom`, `makeEmpty` and `expand` change this box and return it. `union` and `getClosestPoint` write their result into an optional out, the last argument, and return it: a new value when omitted, this box remaining unchanged. `union`'s out may be this box or the other. Its space is its maker's.

```haxe
function new()
var minX:Float
var maxX:Float
var minY:Float
var maxY:Float
var minZ:Float
var maxZ:Float
function set(minX:Float, minY:Float, minZ:Float, maxX:Float, maxY:Float, maxZ:Float):Aabb3d
function makeEmpty():Aabb3d
function copyFrom(other:Aabb3d):Aabb3d
var isEmpty(get, never):Bool
var width(get, never):Float
var height(get, never):Float
var depth(get, never):Float
var centerX(get, never):Float
var centerY(get, never):Float
var centerZ(get, never):Float
function expand(x:Float, y:Float, z:Float):Aabb3d
function union(other:Aabb3d, ?out:Aabb3d):Aabb3d
function contains(x:Float, y:Float, z:Float):Bool
function intersects(other:Aabb3d):Bool
function intersectsSphere(sphere:Sphere):Bool
function getClosestPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
```

- `new`: Creates an empty box.
- `minX`: Gets or sets the least x coordinate; infinity while empty.
- `maxX`: Gets or sets the greatest x coordinate; minus infinity while empty.
- `minY`: Gets or sets the least y coordinate; infinity while empty.
- `maxY`: Gets or sets the greatest y coordinate; minus infinity while empty.
- `minZ`: Gets or sets the least z coordinate; infinity while empty.
- `maxZ`: Gets or sets the greatest z coordinate; minus infinity while empty.
- `set`: Sets the box's coordinates.
  - `minX`: The least x coordinate.
  - `minY`: The least y coordinate.
  - `minZ`: The least z coordinate.
  - `maxX`: The greatest x coordinate.
  - `maxY`: The greatest y coordinate.
  - `maxZ`: The greatest z coordinate.
  - returns: This box.
- `makeEmpty`: Sets the box to empty: it doesn't contain any point.
  - returns: This box.
- `copyFrom`: Sets the box's coordinates to another box's.
  - `other`: The box to copy.
  - returns: This box.
- `isEmpty`: Gets a value indicating whether the box doesn't contain anything: its least coordinate is past its greatest on an axis, as when created or emptied (`makeEmpty`).
- `width`: Gets the width, maxX - minX; 0 while empty.
- `height`: Gets the height, maxY - minY; 0 while empty.
- `depth`: Gets the depth, maxZ - minZ; 0 while empty.
- `centerX`: Gets the center's x coordinate; NaN while empty.
- `centerY`: Gets the center's y coordinate; NaN while empty.
- `centerZ`: Gets the center's z coordinate; NaN while empty.
- `expand`: Grows the box to contain a point.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - `z`: The point's z coordinate.
  - returns: This box.
- `union`: Returns the smallest box containing this box and another.
  - `other`: The other box.
  - `out`: Optional. The box to populate; a new one when omitted. It may be this box or the other.
  - returns: The union.

  An empty box doesn't add anything: the union with one is the other box.
- `contains`: Returns whether a point is in the box, its faces included.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - `z`: The point's z coordinate.
  - returns: True when the point is in the box; false for an empty box.
- `intersects`: Returns whether the box and another overlap, touching faces included.
  - `other`: The other box.
  - returns: True when they overlap; false when either is empty.
- `intersectsSphere`: Returns whether the box and a sphere overlap, touching included.
  - `sphere`: The sphere.
  - returns: True when they overlap; false when either is empty.
- `getClosestPoint`: Returns the point in the box nearest a point.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - `z`: The point's z coordinate.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point: the point itself when in the box, and NaN on each axis for an empty box.
