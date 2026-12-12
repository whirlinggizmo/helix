# SliderConstraint

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/SliderConstraint.hx`](../src/helix/jolt/SliderConstraint.hx), `import helix.jolt.SliderConstraint;`, extends `TwoBodyConstraint`

Represents a slider, created by `SliderConstraintSettings`.

```haxe
function GetCurrentPosition():Float
function SetMaxFrictionForce(inFrictionForce:Float):Void
function GetMaxFrictionForce():Float
function GetMotorSettings():MotorSettings
function SetMotorState(inState:EMotorState):Void
function GetMotorState():EMotorState
function SetTargetVelocity(inVelocity:Float):Void
function GetTargetVelocity():Float
function SetTargetPosition(inPosition:Float):Void
function GetTargetPosition():Float
function SetLimits(inLimitsMin:Float, inLimitsMax:Float):Void
function GetLimitsMin():Float
function GetLimitsMax():Float
function HasLimits():Bool
```

- `GetCurrentPosition`: Returns the slider's position, 0 at the pose the bodies had when the constraint was created.
  - returns: The position, in meters.
- `SetMaxFrictionForce`: Sets the friction force that slows the slider.
  - `inFrictionForce`: The force, in newtons.
- `GetMaxFrictionForce`: Returns the friction force that slows the slider.
  - returns: The force, in newtons.
- `GetMotorSettings`: Returns the motor's settings, which may be changed in place.
  - returns: The settings.
- `SetMotorState`: Sets what the motor drives toward.
  - `inState`: The state.
- `GetMotorState`: Returns what the motor drives toward.
  - returns: The state.
- `SetTargetVelocity`: Sets the velocity the motor drives to, under `EMotorState_Velocity`.
  - `inVelocity`: The velocity, in meters a second.
- `GetTargetVelocity`: Returns the velocity the motor drives to.
  - returns: The velocity, in meters a second.
- `SetTargetPosition`: Sets the position the motor drives to, under `EMotorState_Position`.
  - `inPosition`: The position, in meters.
- `GetTargetPosition`: Returns the position the motor drives to.
  - returns: The position, in meters.
- `SetLimits`: Sets the slider's limits.
  - `inLimitsMin`: The lowest position, in meters.
  - `inLimitsMax`: The highest position, in meters.
- `GetLimitsMin`: Returns the lowest position.
  - returns: The position, in meters.
- `GetLimitsMax`: Returns the highest position.
  - returns: The position, in meters.
- `HasLimits`: Returns whether the slider is limited.
  - returns: True when the slider has a lowest or highest position.
