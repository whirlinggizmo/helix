# B2MotionLocks

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2MotionLocks.hx`](../src/helix/box2d/B2MotionLocks.hx), `import helix.box2d.B2MotionLocks;`

Motion locks to restrict the body movement.

```haxe
function new(?linearX:Bool = false, ?linearY:Bool = false, ?angularZ:Bool = false)
var linearX:Bool
var linearY:Bool
var angularZ:Bool
```

- `new`: Creates one, as C's initializer lists its fields.
  - `linearX`: Optional. Prevent translation along the x-axis.
  - `linearY`: Optional. Prevent translation along the y-axis.
  - `angularZ`: Optional. Prevent rotation around the z-axis.
- `linearX`: Prevent translation along the x-axis.
- `linearY`: Prevent translation along the y-axis.
- `angularZ`: Prevent rotation around the z-axis.
