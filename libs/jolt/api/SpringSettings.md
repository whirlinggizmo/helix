# SpringSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/SpringSettings.hx`](../src/helix/jolt/SpringSettings.hx), `import helix.jolt.SpringSettings;`

Represents a spring: how a constraint's limit or motor pulls back, soft rather than at once.

```haxe
function new()
var mMode:ESpringMode
var mFrequency:Float
var mStiffness:Float
var mDamping:Float
```

- `new`: Creates a rigid spring.
- `mMode`: Gets or sets how the strength is set. Defaults to `ESpringMode_FrequencyAndDamping`.
- `mFrequency`: Gets or sets the frequency, in hertz: 0 is rigid, at once. Defaults to 0.
- `mStiffness`: Gets or sets the stiffness, in newtons a meter, under `ESpringMode_StiffnessAndDamping`. Defaults to 0.
- `mDamping`: Gets or sets the damping: 0 swings forever, 1 settles without overshooting. Defaults to 0.
