# RayCastResult

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/RayCastResult.hx`](../src/helix/jolt/RayCastResult.hx), `import helix.jolt.RayCastResult;`

Represents a ray cast's hit.

```haxe
function new()
var mBodyID:BodyID
var mFraction:Float
var mSubShapeID2:SubShapeID
```

- `new`: Creates a result without a hit.
- `mBodyID`: Gets or sets the body hit.
- `mFraction`: Gets or sets how far along the ray the hit is, 0 to 1: `RRayCast.GetPointOnRay` returns the point.
- `mSubShapeID2`: Gets or sets the part of the body's shape hit, for the normal there: `physicsSystem.GetBodyLockInterfaceNoLock().TryGetBody(hit.mBodyID).GetWorldSpaceSurfaceNormal(hit.mSubShapeID2, point)`.
