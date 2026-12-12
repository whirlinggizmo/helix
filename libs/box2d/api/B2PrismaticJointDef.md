# B2PrismaticJointDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2PrismaticJointDef.hx`](../src/helix/box2d/B2PrismaticJointDef.hx), `import helix.box2d.B2PrismaticJointDef;`

Allows body B to slide along the x-axis of the local frame in body A, without rotation relative to it.

```haxe
function new()
var base:B2JointDef
var enableSpring:Bool
var hertz:Float
var dampingRatio:Float
var targetTranslation:Float
var enableLimit:Bool
var lowerTranslation:Float
var upperTranslation:Float
var enableMotor:Bool
var maxMotorForce:Float
var motorSpeed:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultPrismaticJointDef()` returns. The structs it contains are created with it.
- `base`: Base joint definition. Its bodies, frames and thresholds are set here.
- `enableSpring`: Whether a linear spring acts along the joint axis. Defaults to false.
- `hertz`: The spring stiffness, in cycles per second. Defaults to 0.
- `dampingRatio`: The spring damping ratio, non-dimensional. Defaults to 0.
- `targetTranslation`: The translation the spring aims for, in length units. Defaults to 0.
- `enableLimit`: Whether the translation is limited. Defaults to false.
- `lowerTranslation`: The lowest translation the limit allows, in length units. Defaults to 0.
- `upperTranslation`: The highest translation the limit allows, in length units. Defaults to 0.
- `enableMotor`: Whether the joint motor is on. Defaults to false.
- `maxMotorForce`: The most force the motor applies, typically in newtons. Defaults to 0.
- `motorSpeed`: The speed the motor aims for, typically in meters per second. Defaults to 0.
