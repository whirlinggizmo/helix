# SliderConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/SliderConstraintSettings.hx`](../src/helix/jolt/SliderConstraintSettings.hx), `import helix.jolt.SliderConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint allowing two bodies to move apart along one axis, without turning: a drawer, a piston.

```haxe
function new()
var mAutoDetectPoint:Bool
var mPoint1:RVec3
var mSliderAxis1:Vec3
var mNormalAxis1:Vec3
var mPoint2:RVec3
var mSliderAxis2:Vec3
var mNormalAxis2:Vec3
var mLimitsMin:Float
var mLimitsMax:Float
var mLimitsSpringSettings:SpringSettings
var mMaxFrictionForce:Float
var mMotorSettings:MotorSettings
```

- `new`: Creates the settings.
- `mAutoDetectPoint`: Gets or sets a value indicating whether the point is where the bodies are when the constraint is created. Defaults to false.
- `mPoint1`: Gets or sets the slider's point on the first body, in meters. Defaults to (0, 0, 0).
- `mSliderAxis1`: Gets or sets the slider's axis on the first body. Defaults to (1, 0, 0).
- `mNormalAxis1`: Gets or sets an axis at right angles to the slider's on the first body. Defaults to (0, 1, 0).
- `mPoint2`: Gets or sets the slider's point on the second body, in meters. Defaults to (0, 0, 0).
- `mSliderAxis2`: Gets or sets the slider's axis on the second body. Defaults to (1, 0, 0).
- `mNormalAxis2`: Gets or sets an axis at right angles to the slider's on the second body. Defaults to (0, 1, 0).
- `mLimitsMin`: Gets or sets the lowest position, in meters. Defaults to minus the largest float, which doesn't limit the position.
- `mLimitsMax`: Gets or sets the highest position, in meters. Defaults to the largest float, which doesn't limit the position.
- `mLimitsSpringSettings`: Gets or sets the spring at the positions' limits. Rigid by default.
- `mMaxFrictionForce`: Gets or sets the friction force that slows the slider, in newtons. Defaults to 0.
- `mMotorSettings`: Gets or sets the motor: by default without a force limit, and off until the constraint's `SetMotorState`.
