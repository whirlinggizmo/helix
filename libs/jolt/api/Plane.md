# Plane

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/Plane.hx`](../src/helix/jolt/Plane.hx), `import helix.jolt.Plane;`

Represents a plane, by its normal and its distance from the origin.

```haxe
function new(inNormal:Vec3, inConstant:Float)
function GetNormal(?out:Vec3):Vec3
function GetConstant():Float
```

- `new`: Creates a plane: the points p where `inNormal.Dot(p) + inConstant` is 0.
  - `inNormal`: The normal, of length 1.
  - `inConstant`: The plane's signed distance from the origin, along the normal, negated.
- `GetNormal`: Returns the normal.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The normal.
- `GetConstant`: Returns the plane's constant.
  - returns: The constant.
