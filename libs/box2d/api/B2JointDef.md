# B2JointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2JointDef.hx`](../src/helix/box2d/B2JointDef.hx), `import helix.box2d.B2JointDef;`

The settings every joint type shares, stored in the `base` field of each joint definition. The local frames are measured from each body's origin and not its center of mass, since the center of mass may not be known yet and changes when shapes are added or removed.

```haxe
function new()
var userData:Dynamic
var bodyIdA:B2BodyId
var bodyIdB:B2BodyId
var localFrameA:B2Transform
var localFrameB:B2Transform
var forceThreshold:Float
var torqueThreshold:Float
var constraintHertz:Float
var constraintDampingRatio:Float
var drawScale:Float
var collideConnected:Bool
```

- `new`: Creates one containing the base values that every joint's default definition starts from, as `b2DefaultDistanceJointDef()` and the other default functions set in their `base`.
- `userData`: Any Haxe value the application stores with the joint, returned as set. Defaults to null.
- `bodyIdA`: The first attached body. Defaults to the null id, which must be replaced.
- `bodyIdB`: The second attached body. Defaults to the null id, which must be replaced.
- `localFrameA`: The joint's frame in the first body, measured from the body's origin. Defaults to the body's origin without rotation.
- `localFrameB`: The joint's frame in the second body, measured from the body's origin. Defaults to the body's origin without rotation.
- `forceThreshold`: The force above which an awake joint reports a joint event, in newtons. Defaults to the largest float, so a joint event isn't reported.
- `torqueThreshold`: The torque above which an awake joint reports a joint event, in newton-meters. Defaults to the largest float, so a joint event isn't reported.
- `constraintHertz`: The stiffness of the joint's constraint, in cycles per second. An advanced setting. Defaults to 60.
- `constraintDampingRatio`: The damping ratio of the joint's constraint, non-dimensional. An advanced setting. Defaults to 2.
- `drawScale`: The scale of the joint when debug drawn. Defaults to the world's length units per meter.
- `collideConnected`: Whether the two attached bodies collide with each other. Defaults to false.
