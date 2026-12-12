# B2RevoluteJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2RevoluteJointDef.hx`](../src/helix/box2d/B2RevoluteJointDef.hx), `import helix.box2d.B2RevoluteJointDef;`

Fixes a point on body B to a point on body A, so the bodies rotate about it like a hinge.

```haxe
function new()
var base:B2JointDef
var targetAngle:Float
var enableSpring:Bool
var hertz:Float
var dampingRatio:Float
var enableLimit:Bool
var lowerAngle:Float
var upperAngle:Float
var enableMotor:Bool
var maxMotorTorque:Float
var motorSpeed:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultRevoluteJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
- `targetAngle`: The angle the spring aims for, in radians. Defaults to 0.
- `enableSpring`: Whether a rotational spring acts on the hinge. Defaults to false.
- `hertz`: The spring stiffness, in cycles per second. Defaults to 0.
- `dampingRatio`: The spring damping ratio, non-dimensional. Defaults to 0.
- `enableLimit`: Whether the angle is limited. Defaults to false.
- `lowerAngle`: The lowest angle the limit allows, in radians. At least -0.99 times pi. Defaults to 0.
- `upperAngle`: The highest angle the limit allows, in radians. At most 0.99 times pi. Defaults to 0.
- `enableMotor`: Whether the joint motor is on. Defaults to false.
- `maxMotorTorque`: The most torque the motor applies, typically in newton-meters. Defaults to 0.
- `motorSpeed`: The speed the motor aims for, in radians per second: body B's angular velocity relative to body A's. Positive turns body B counterclockwise relative to body A. Defaults to 0.
