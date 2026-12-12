# MotorSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/MotorSettings.hx`](../src/helix/jolt/MotorSettings.hx), `import helix.jolt.MotorSettings;`

Represents a constraint's motor: how hard it drives, and how its target is reached.

```haxe
function new()
var mSpringSettings:SpringSettings
var mMinForceLimit:Float
var mMaxForceLimit:Float
var mMinTorqueLimit:Float
var mMaxTorqueLimit:Float
```

- `new`: Creates a motor without a limit.
- `mSpringSettings`: Gets or sets the spring the motor drives to a position with. Defaults to 2 hertz, damping 1.
- `mMinForceLimit`: Gets or sets the most force the motor pushes back with, in newtons, 0 or less. Defaults to minus the largest float.
- `mMaxForceLimit`: Gets or sets the most force the motor pushes with, in newtons. Defaults to the largest float.
- `mMinTorqueLimit`: Gets or sets the most torque the motor turns back with, in newton meters, 0 or less. Defaults to minus the largest float.
- `mMaxTorqueLimit`: Gets or sets the most torque the motor turns with, in newton meters. Defaults to the largest float.
