# Aabb2d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Aabb2d.hx`](../src/helix/geometry/Aabb2d.hx), `import helix.geometry.Aabb2d;`

Represents an axis-aligned box in 2 dimensions: its least and greatest coordinate on each axis.

A new box is empty (its least coordinates past its greatest), so expanding it by a first point sets it to that point. `set`, `copyFrom`, `makeEmpty` and `expand` change this box and return it. `union` and `intersection` write their result into an optional out, the last argument, and return it: a new box when it is omitted, this one remaining unchanged; the out may be this box or the other. Its space is its maker's.

```haxe
function new()
var minX:Float
var maxX:Float
var minY:Float
var maxY:Float
function set(minX:Float, minY:Float, maxX:Float, maxY:Float):Aabb2d
function makeEmpty():Aabb2d
function copyFrom(other:Aabb2d):Aabb2d
var isEmpty(get, never):Bool
var width(get, never):Float
var height(get, never):Float
var centerX(get, never):Float
var centerY(get, never):Float
function expand(x:Float, y:Float):Aabb2d
function union(other:Aabb2d, ?out:Aabb2d):Aabb2d
function contains(x:Float, y:Float):Bool
function intersection(other:Aabb2d, ?out:Aabb2d):Aabb2d
function intersects(other:Aabb2d):Bool
```

- `new`: Creates an empty box.
- `minX`: Gets or sets the least x coordinate; infinity while empty.
- `maxX`: Gets or sets the greatest x coordinate; minus infinity while empty.
- `minY`: Gets or sets the least y coordinate; infinity while empty.
- `maxY`: Gets or sets the greatest y coordinate; minus infinity while empty.
- `set`: Sets the box's coordinates.
  - `minX`: The least x coordinate.
  - `minY`: The least y coordinate.
  - `maxX`: The greatest x coordinate.
  - `maxY`: The greatest y coordinate.
  - returns: This box.
- `makeEmpty`: Sets the box to empty: it doesn't contain any point.
  - returns: This box.
- `copyFrom`: Sets the box's coordinates to another box's.
  - `other`: The box to copy.
  - returns: This box.
- `isEmpty`: Gets a value indicating whether the box doesn't contain anything: its least coordinate is past its greatest on an axis, as when created or emptied (`makeEmpty`).
- `width`: Gets the width, maxX - minX; 0 while empty.
- `height`: Gets the height, maxY - minY; 0 while empty.
- `centerX`: Gets the center's x coordinate; NaN while empty.
- `centerY`: Gets the center's y coordinate; NaN while empty.
- `expand`: Grows the box to contain a point.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - returns: This box.
- `union`: Returns the smallest box containing this box and another.
  - `other`: The other box.
  - `out`: Optional. The box to populate; a new one when omitted. It may be this box or the other.
  - returns: The union.

  An empty box doesn't add anything: the union with one is the other box.
- `contains`: Returns whether a point is in the box, its edges included.
  - `x`: The point's x coordinate.
  - `y`: The point's y coordinate.
  - returns: True when the point is in the box; false for an empty box.
- `intersection`: Returns where this box and another overlap: a box without width or height where they only touch, an empty one where they don't.
  - `other`: The other box.
  - `out`: Optional. The box to populate; a new one when omitted. It may be this box or the other.
  - returns: The overlap.
- `intersects`: Returns whether the box and another overlap, touching edges included.
  - `other`: The other box.
  - returns: True when they overlap; false when either is empty.
