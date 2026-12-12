# CylinderShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CylinderShape.hx`](../src/helix/jolt/CylinderShape.hx), `import helix.jolt.CylinderShape;`, extends `ConvexShape`

Represents a cylinder along y, centered on its body.

```haxe
function new(inHalfHeight:Float, inRadius:Float, ?inConvexRadius:Float = 0.05)
function GetRadius():Float
function GetHalfHeight():Float
```

- `new`: Creates a cylinder.
  - `inHalfHeight`: Half the height, in meters.
  - `inRadius`: The radius, in meters.
  - `inConvexRadius`: Optional. The rounding of the edges, in meters; defaults to 0.05.
- `GetRadius`: Returns the radius.
  - returns: The radius, in meters.
- `GetHalfHeight`: Returns half the height.
  - returns: The half height, in meters.
