# B2DistanceJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2DistanceJointDef.hx`](../src/helix/box2d/B2DistanceJointDef.hx), `import helix.box2d.B2DistanceJointDef;`

Maintains a point on body A and a point on body B at a distance, like a segment. Useful for ropes and springs.

```haxe
function new()
var base:B2JointDef
var length:Float
var enableSpring:Bool
var lowerSpringForce:Float
var upperSpringForce:Float
var hertz:Float
var dampingRatio:Float
var enableLimit:Bool
var minLength:Float
var maxLength:Float
var enableMotor:Bool
var maxMotorForce:Float
var motorSpeed:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultDistanceJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
- `length`: The rest length of the joint, in length units. Clamped to a stable minimum. Defaults to 1.
- `enableSpring`: Whether the joint acts as a spring. When false the joint is rigid, and its limit and motor are ignored. Defaults to false.
- `lowerSpringForce`: The most tension the spring can sustain, as a force. Defaults to the most negative float.
- `upperSpringForce`: The most compression the spring can sustain, as a force. Defaults to the largest float.
- `hertz`: The spring stiffness, in cycles per second. Defaults to 0.
- `dampingRatio`: The spring damping ratio, non-dimensional. Defaults to 0.
- `enableLimit`: Whether the joint maintains its length between `minLength` and `maxLength`. Defaults to false.
- `minLength`: The shortest length for the limit, in length units. Clamped to a stable minimum. Defaults to 0.
- `maxLength`: The longest length for the limit, in length units. At least `minLength`. Defaults to `B2_HUGE`.
- `enableMotor`: Whether the joint motor is on. Defaults to false.
- `maxMotorForce`: The most force the motor applies, usually in newtons. Defaults to 0.
- `motorSpeed`: The speed the motor aims for, usually in meters per second. Defaults to 0.
