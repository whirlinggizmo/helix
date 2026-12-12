# B2MotorJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2MotorJointDef.hx`](../src/helix/box2d/B2MotorJointDef.hx), `import helix.box2d.B2MotorJointDef;`

Controls the relative velocity, and optionally the relative transform, of two bodies. With a velocity of zero it acts like top-down friction.

```haxe
function new()
var base:B2JointDef
var linearVelocity:B2Vec2
var maxVelocityForce:Float
var angularVelocity:Float
var maxVelocityTorque:Float
var linearHertz:Float
var linearDampingRatio:Float
var maxSpringForce:Float
var angularHertz:Float
var angularDampingRatio:Float
var maxSpringTorque:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultMotorJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
- `linearVelocity`: The linear velocity to aim for, in meters per second. Defaults to zero.
- `maxVelocityForce`: The most force the motor applies to reach the linear velocity, in newtons. Defaults to 0.
- `angularVelocity`: The angular velocity to aim for, in radians per second. Defaults to 0.
- `maxVelocityTorque`: The most torque the motor applies to reach the angular velocity, in newton-meters. Defaults to 0.
- `linearHertz`: The stiffness of the linear spring that maintains the relative position, in cycles per second. Defaults to 0.
- `linearDampingRatio`: The damping ratio of the linear spring, non-dimensional. Defaults to 0.
- `maxSpringForce`: The most force the linear spring applies, in newtons. Defaults to 0.
- `angularHertz`: The stiffness of the angular spring that maintains the relative angle, in cycles per second. Defaults to 0.
- `angularDampingRatio`: The damping ratio of the angular spring, non-dimensional. Defaults to 0.
- `maxSpringTorque`: The most torque the angular spring applies, in newton-meters. Defaults to 0.
