# AABox

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/AABox.hx`](../src/helix/jolt/AABox.hx), `import helix.jolt.AABox;`

Represents an axis-aligned box, by its lowest and highest corners.

```haxe
function new(?inMin:Vec3, ?inMax:Vec3)
var mMin:Vec3
var mMax:Vec3
function GetCenter(?out:Vec3):Vec3
function GetExtent(?out:Vec3):Vec3
```

- `new`: Creates a box.
  - `inMin`: Optional. The lowest corner; defaults to (0, 0, 0).
  - `inMax`: Optional. The highest corner; defaults to (0, 0, 0).
- `mMin`: Gets or sets the lowest corner.
- `mMax`: Gets or sets the highest corner.
- `GetCenter`: Returns the box's center.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The center.
- `GetExtent`: Returns half the box's size along each axis.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The half extent.
