# B2CollisionPlane

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2CollisionPlane.hx`](../src/helix/box2d/B2CollisionPlane.hx), `import helix.box2d.B2CollisionPlane;`

A collision plane for `b2SolvePlanes` and `b2ClipVector`. An application usually creates one from each hit `B2PlaneResult` of `b2World_CollideMover`.

```haxe
function new(?plane:B2Plane, ?pushLimit:Float = 0., ?push:Float = 0., ?clipVelocity:Bool = false)
var plane:B2Plane
var pushLimit:Float
var push:Float
var clipVelocity:Bool
```

- `new`: Creates one, as C's initializer lists its fields.
  - `plane`: Optional. The plane. A plane with a zero normal and offset when omitted.
  - `pushLimit`: Optional. The most the plane can push. Zero when omitted.
  - `push`: Optional. The push. Zero when omitted.
  - `clipVelocity`: Optional. Whether `b2ClipVector` clips against the plane. False when omitted.
- `plane`: The collision plane between the mover and a shape, relative to the mover's position.
- `pushLimit`: How far the plane can push the mover, usually in meters. A huge value, such as C's `FLT_MAX` (3.4028234663852886e38), causes the plane to be as rigid as possible. Lower values cause the collision to be soft.
- `push`: How far the plane pushed the mover, usually in meters. `b2SolvePlanes` sets it.
- `clipVelocity`: Whether `b2ClipVector` clips against this plane. False for a soft collision.
