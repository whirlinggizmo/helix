# B2WheelJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2WheelJointDef.hx`](../src/helix/box2d/B2WheelJointDef.hx), `import helix.box2d.B2WheelJointDef;`

Constrains body B to be a wheel that rotates freely and slides along the x-axis of the local frame in body A, usually with a spring for the suspension.

```haxe
function new()
var base:B2JointDef
var enableSpring:Bool
var hertz:Float
var dampingRatio:Float
var enableLimit:Bool
var lowerTranslation:Float
var upperTranslation:Float
var enableMotor:Bool
var maxMotorTorque:Float
var motorSpeed:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultWheelJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
- `enableSpring`: Whether a linear spring acts along the local axis. Defaults to true.
- `hertz`: The spring stiffness, in cycles per second. Defaults to 1.
- `dampingRatio`: The spring damping ratio, non-dimensional. Defaults to 0.7.
- `enableLimit`: Whether the translation along the axis is limited. Defaults to false.
- `lowerTranslation`: The lowest translation the limit allows, in length units. Defaults to 0.
- `upperTranslation`: The highest translation the limit allows, in length units. Defaults to 0.
- `enableMotor`: Whether the rotational motor is on. Defaults to false.
- `maxMotorTorque`: The most torque the motor applies, typically in newton-meters. Defaults to 0.
- `motorSpeed`: The speed the motor aims for, in radians per second: body B's angular velocity relative to body A's. Positive turns body B counterclockwise relative to body A, so a wheel rolling toward +x on level ground requires a negative speed. Defaults to 0.
