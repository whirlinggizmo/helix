# RRayCast

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/RRayCast.hx`](../src/helix/jolt/RRayCast.hx), `import helix.jolt.RRayCast;`

Represents a ray: an origin and a direction whose length is how far the ray reaches.

```haxe
function new(?inOrigin:RVec3, ?inDirection:Vec3)
var mOrigin:RVec3
var mDirection:Vec3
function GetPointOnRay(inFraction:Float, ?out:RVec3):RVec3
```

- `new`: Creates a ray.
  - `inOrigin`: Optional. The origin; defaults to (0, 0, 0).
  - `inDirection`: Optional. The direction and reach; defaults to (0, 0, 0).
- `mOrigin`: Gets or sets the origin, in meters.
- `mDirection`: Gets or sets the direction, its length how far the ray reaches, in meters.
- `GetPointOnRay`: Returns the point a fraction of the way along the ray, such as a hit's.
  - `inFraction`: The fraction, from a result's `mFraction`.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point, in meters.
