# SixDOFConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/SixDOFConstraintSettings.hx`](../src/helix/jolt/SixDOFConstraintSettings.hx), `import helix.jolt.SixDOFConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint whose six axes (three of moving, three of turning) are each free, fixed or limited, with a motor each.

```haxe
function new()
var mPosition1:RVec3
var mAxisX1:Vec3
var mAxisY1:Vec3
var mPosition2:RVec3
var mAxisX2:Vec3
var mAxisY2:Vec3
var mMaxFriction:Array<Float>
var mLimitMin:Array<Float>
var mLimitMax:Array<Float>
var mLimitsSpringSettings:Array<SpringSettings>
var mMotorSettings:Array<MotorSettings>
function MakeFreeAxis(inAxis:SixDOFConstraintSettings_EAxis):Void
function MakeFixedAxis(inAxis:SixDOFConstraintSettings_EAxis):Void
function SetLimitedAxis(inAxis:SixDOFConstraintSettings_EAxis, inMin:Float, inMax:Float):Void
function IsFreeAxis(inAxis:SixDOFConstraintSettings_EAxis):Bool
function IsFixedAxis(inAxis:SixDOFConstraintSettings_EAxis):Bool
```

- `new`: Creates the settings with every axis free.
- `mPosition1`: Gets or sets the constraint's point on the first body, in meters. Defaults to (0, 0, 0).
- `mAxisX1`: Gets or sets the constraint's x axis on the first body. Defaults to (1, 0, 0).
- `mAxisY1`: Gets or sets the constraint's y axis on the first body. Defaults to (0, 1, 0).
- `mPosition2`: Gets or sets the constraint's point on the second body, in meters. Defaults to (0, 0, 0).
- `mAxisX2`: Gets or sets the constraint's x axis on the second body. Defaults to (1, 0, 0).
- `mAxisY2`: Gets or sets the constraint's y axis on the second body. Defaults to (0, 1, 0).
- `mMaxFriction`: Gets or sets each axis' friction, by `SixDOFConstraintSettings_EAxis`: a force, in newtons, or a torque, in newton meters.
- `mLimitMin`: Gets or sets each axis' lowest value, by `SixDOFConstraintSettings_EAxis`: meters or radians.
- `mLimitMax`: Gets or sets each axis' highest value, by `SixDOFConstraintSettings_EAxis`: meters or radians.
- `mLimitsSpringSettings`: Gets or sets each axis' spring at its limits, by `SixDOFConstraintSettings_EAxis`.
- `mMotorSettings`: Gets or sets each axis' motor, by `SixDOFConstraintSettings_EAxis`.
- `MakeFreeAxis`: Frees an axis.
  - `inAxis`: The axis.
- `MakeFixedAxis`: Fixes an axis.
  - `inAxis`: The axis.
- `SetLimitedAxis`: Limits an axis to a range.
  - `inAxis`: The axis.
  - `inMin`: The lowest value: meters or radians.
  - `inMax`: The highest value: meters or radians.
- `IsFreeAxis`: Returns whether an axis is free.
  - `inAxis`: The axis.
  - returns: True when free.
- `IsFixedAxis`: Returns whether an axis is fixed.
  - `inAxis`: The axis.
  - returns: True when fixed.
