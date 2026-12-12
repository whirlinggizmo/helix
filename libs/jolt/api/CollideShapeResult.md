# CollideShapeResult

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollideShapeResult.hx`](../src/helix/jolt/CollideShapeResult.hx), `import helix.jolt.CollideShapeResult;`

Represents a body a shape overlaps, and where.

```haxe
function new()
var mContactPointOn1:Vec3
var mContactPointOn2:Vec3
var mPenetrationAxis:Vec3
var mPenetrationDepth:Float
var mSubShapeID1:SubShapeID
var mSubShapeID2:SubShapeID
var mBodyID2:BodyID
```

- `new`: Creates an empty result.
- `mContactPointOn1`: Gets or sets the deepest point on the query's shape, in the world, in meters.
- `mContactPointOn2`: Gets or sets the deepest point on the body's shape, in the world, in meters.
- `mPenetrationAxis`: Gets or sets the direction the query's shape moves to exit the body, its length any.
- `mPenetrationDepth`: Gets or sets how deep the shapes overlap, in meters.
- `mSubShapeID1`: Gets or sets the part of the query's shape.
- `mSubShapeID2`: Gets or sets the part of the body's shape.
- `mBodyID2`: Gets or sets the body.
