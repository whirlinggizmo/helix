# SixDOFConstraint

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/SixDOFConstraint.hx`](../src/helix/jolt/SixDOFConstraint.hx), `import helix.jolt.SixDOFConstraint;`, extends `TwoBodyConstraint`

Represents a six degrees of freedom constraint, created by `SixDOFConstraintSettings`. Its targets are in the constraint's space, which `CS` ends their names with.

```haxe
function SetTranslationLimits(inLimitMin:Vec3, inLimitMax:Vec3):Void
function SetRotationLimits(inLimitMin:Vec3, inLimitMax:Vec3):Void
function GetLimitsMin(inAxis:SixDOFConstraintSettings_EAxis):Float
function GetLimitsMax(inAxis:SixDOFConstraintSettings_EAxis):Float
function IsFixedAxis(inAxis:SixDOFConstraintSettings_EAxis):Bool
function IsFreeAxis(inAxis:SixDOFConstraintSettings_EAxis):Bool
function SetMaxFriction(inAxis:SixDOFConstraintSettings_EAxis, inFriction:Float):Void
function GetMotorSettings(inAxis:SixDOFConstraintSettings_EAxis):MotorSettings
function SetMotorState(inAxis:SixDOFConstraintSettings_EAxis, inState:EMotorState):Void
function GetMotorState(inAxis:SixDOFConstraintSettings_EAxis):EMotorState
function SetTargetVelocityCS(inVelocity:Vec3):Void
function SetTargetAngularVelocityCS(inAngularVelocity:Vec3):Void
function SetTargetPositionCS(inPosition:Vec3):Void
function SetTargetOrientationCS(inOrientation:Quat):Void
```

- `SetTranslationLimits`: Sets the limits of moving along each axis.
  - `inLimitMin`: The lowest positions, in meters.
  - `inLimitMax`: The highest positions, in meters.
- `SetRotationLimits`: Sets the limits of turning about each axis.
  - `inLimitMin`: The smallest angles, in radians.
  - `inLimitMax`: The largest angles, in radians.
- `GetLimitsMin`: Returns an axis' lowest value.
  - `inAxis`: The axis.
  - returns: The value: meters or radians.
- `GetLimitsMax`: Returns an axis' highest value.
  - `inAxis`: The axis.
  - returns: The value: meters or radians.
- `IsFixedAxis`: Returns whether an axis is fixed.
  - `inAxis`: The axis.
  - returns: True when fixed.
- `IsFreeAxis`: Returns whether an axis is free.
  - `inAxis`: The axis.
  - returns: True when free.
- `SetMaxFriction`: Sets an axis' friction.
  - `inAxis`: The axis.
  - `inFriction`: A force, in newtons, or a torque, in newton meters.
- `GetMotorSettings`: Returns an axis' motor settings, which may be changed in place.
  - `inAxis`: The axis.
  - returns: The settings.
- `SetMotorState`: Sets what an axis' motor drives toward.
  - `inAxis`: The axis.
  - `inState`: The state.
- `GetMotorState`: Returns what an axis' motor drives toward.
  - `inAxis`: The axis.
  - returns: The state.
- `SetTargetVelocityCS`: Sets the velocity the motors drive to.
  - `inVelocity`: The velocity, in meters a second.
- `SetTargetAngularVelocityCS`: Sets the angular velocity the motors drive to.
  - `inAngularVelocity`: The angular velocity, in radians a second about each axis.
- `SetTargetPositionCS`: Sets the position the motors drive to.
  - `inPosition`: The position, in meters.
- `SetTargetOrientationCS`: Sets the rotation the motors drive to.
  - `inOrientation`: The rotation.
