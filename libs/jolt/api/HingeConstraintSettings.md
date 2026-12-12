# HingeConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/HingeConstraintSettings.hx`](../src/helix/jolt/HingeConstraintSettings.hx), `import helix.jolt.HingeConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint allowing two bodies to turn about one axis: a door, a wheel.

```haxe
function new()
var mPoint1:RVec3
var mHingeAxis1:Vec3
var mNormalAxis1:Vec3
var mPoint2:RVec3
var mHingeAxis2:Vec3
var mNormalAxis2:Vec3
var mLimitsMin:Float
var mLimitsMax:Float
var mLimitsSpringSettings:SpringSettings
var mMaxFrictionTorque:Float
var mMotorSettings:MotorSettings
```

- `new`: Creates the settings.
- `mPoint1`: Gets or sets the hinge's point on the first body, in meters. Defaults to (0, 0, 0).
- `mHingeAxis1`: Gets or sets the hinge's axis on the first body. Defaults to (0, 1, 0).
- `mNormalAxis1`: Gets or sets an axis at right angles to the hinge's on the first body, from which the angle is measured. Defaults to (1, 0, 0).
- `mPoint2`: Gets or sets the hinge's point on the second body, in meters. Defaults to (0, 0, 0).
- `mHingeAxis2`: Gets or sets the hinge's axis on the second body. Defaults to (0, 1, 0).
- `mNormalAxis2`: Gets or sets an axis at right angles to the hinge's on the second body. Defaults to (1, 0, 0).
- `mLimitsMin`: Gets or sets the smallest angle, in radians, -pi to 0. Defaults to -pi, which doesn't limit the angle.
- `mLimitsMax`: Gets or sets the largest angle, in radians, 0 to pi. Defaults to pi, which doesn't limit the angle.
- `mLimitsSpringSettings`: Gets or sets the spring at the angles' limits. Rigid by default.
- `mMaxFrictionTorque`: Gets or sets the friction torque that slows the hinge, in newton meters. Defaults to 0.
- `mMotorSettings`: Gets or sets the motor: by default without a force limit, and off until the constraint's `SetMotorState`.
