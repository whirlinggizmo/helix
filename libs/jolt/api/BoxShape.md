# BoxShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/BoxShape.hx`](../src/helix/jolt/BoxShape.hx), `import helix.jolt.BoxShape;`, extends `ConvexShape`

Represents a box, centered on its body.

```haxe
function new(inHalfExtent:Vec3, ?inConvexRadius:Float = 0.05)
function GetHalfExtent(?out:Vec3):Vec3
```

- `new`: Creates a box.
  - `inHalfExtent`: Half the box's size along each axis, in meters.
  - `inConvexRadius`: Optional. The rounding of the box's edges, in meters, at most the smallest half extent; defaults to 0.05.
- `GetHalfExtent`: Returns half the box's size along each axis.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The half extent, in meters.
