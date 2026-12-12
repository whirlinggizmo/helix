# RShapeCast

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/RShapeCast.hx`](../src/helix/jolt/RShapeCast.hx), `import helix.jolt.RShapeCast;`

Represents a shape swept along a line: a sphere for a thick ray, a character's capsule for where it would stop.

```haxe
function new(inShape:Shape, inScale:Vec3, inCenterOfMassStart:RMat44, inDirection:Vec3)
var mShape(default, null):Shape
var mScale(default, null):Vec3
var mCenterOfMassStart(default, null):RMat44
var mDirection(default, null):Vec3
function GetPointOnRay(inFraction:Float, ?out:RVec3):RVec3
```

- `new`: Creates a shape cast.
  - `inShape`: The shape.
  - `inScale`: The shape's scale.
  - `inCenterOfMassStart`: The transform of the shape's center of mass at the start.
  - `inDirection`: The direction, its length how far the shape is swept, in meters.
- `mShape`: Gets the shape.
- `mScale`: Gets the shape's scale.
- `mCenterOfMassStart`: Gets the transform of the shape's center of mass at the start.
- `mDirection`: Gets the direction, its length how far the shape is swept, in meters.
- `GetPointOnRay`: Returns where the shape's center of mass is a fraction of the way along the cast.
  - `inFraction`: The fraction, from a result's `mFraction`.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point, in meters.
