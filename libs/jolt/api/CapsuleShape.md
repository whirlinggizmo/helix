# CapsuleShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CapsuleShape.hx`](../src/helix/jolt/CapsuleShape.hx), `import helix.jolt.CapsuleShape;`, extends `ConvexShape`

Represents a capsule along y, centered on its body: a cylinder with a half sphere on each end, as a standing character.

```haxe
function new(inHalfHeightOfCylinder:Float, inRadius:Float)
function GetRadius():Float
function GetHalfHeightOfCylinder():Float
```

- `new`: Creates a capsule.
  - `inHalfHeightOfCylinder`: Half the cylinder's height, without the ends, in meters.
  - `inRadius`: The radius, in meters.
- `GetRadius`: Returns the radius.
  - returns: The radius, in meters.
- `GetHalfHeightOfCylinder`: Returns half the cylinder's height, without the ends.
  - returns: The half height, in meters.
