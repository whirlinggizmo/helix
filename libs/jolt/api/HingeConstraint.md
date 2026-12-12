# HingeConstraint

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/HingeConstraint.hx`](../src/helix/jolt/HingeConstraint.hx), `import helix.jolt.HingeConstraint;`, extends `TwoBodyConstraint`

Represents a hinge, created by `HingeConstraintSettings`.

```haxe
function GetCurrentAngle():Float
function SetMaxFrictionTorque(inFrictionTorque:Float):Void
function GetMaxFrictionTorque():Float
function GetMotorSettings():MotorSettings
function SetMotorState(inState:EMotorState):Void
function GetMotorState():EMotorState
function SetTargetAngularVelocity(inAngularVelocity:Float):Void
function GetTargetAngularVelocity():Float
function SetTargetAngle(inAngle:Float):Void
function GetTargetAngle():Float
function SetLimits(inLimitsMin:Float, inLimitsMax:Float):Void
function GetLimitsMin():Float
function GetLimitsMax():Float
function HasLimits():Bool
```

- `GetCurrentAngle`: Returns the hinge's angle, 0 at the pose the bodies had when the constraint was created.
  - returns: The angle, in radians.
- `SetMaxFrictionTorque`: Sets the friction torque that slows the hinge.
  - `inFrictionTorque`: The torque, in newton meters.
- `GetMaxFrictionTorque`: Returns the friction torque that slows the hinge.
  - returns: The torque, in newton meters.
- `GetMotorSettings`: Returns the motor's settings, which may be changed in place.
  - returns: The settings.
- `SetMotorState`: Sets what the motor drives toward.
  - `inState`: The state.
- `GetMotorState`: Returns what the motor drives toward.
  - returns: The state.
- `SetTargetAngularVelocity`: Sets the angular velocity the motor drives to, under `EMotorState_Velocity`.
  - `inAngularVelocity`: The angular velocity, in radians a second.
- `GetTargetAngularVelocity`: Returns the angular velocity the motor drives to.
  - returns: The angular velocity, in radians a second.
- `SetTargetAngle`: Sets the angle the motor drives to, under `EMotorState_Position`.
  - `inAngle`: The angle, in radians.
- `GetTargetAngle`: Returns the angle the motor drives to.
  - returns: The angle, in radians.
- `SetLimits`: Sets the hinge's limits.
  - `inLimitsMin`: The smallest angle, in radians, -pi to 0.
  - `inLimitsMax`: The largest angle, in radians, 0 to pi.
- `GetLimitsMin`: Returns the smallest angle.
  - returns: The angle, in radians.
- `GetLimitsMax`: Returns the largest angle.
  - returns: The angle, in radians.
- `HasLimits`: Returns whether the hinge is limited.
  - returns: True when the limits are narrower than a whole turn.
