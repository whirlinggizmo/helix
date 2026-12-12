# FixedConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/FixedConstraintSettings.hx`](../src/helix/jolt/FixedConstraintSettings.hx), `import helix.jolt.FixedConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint attaching two bodies together, as if welded.

```haxe
function new()
var mAutoDetectPoint:Bool
var mPoint1:RVec3
var mPoint2:RVec3
```

- `new`: Creates the settings.
- `mAutoDetectPoint`: Gets or sets a value indicating whether the weld is where the bodies are when the constraint is created, the points and axes ignored. Defaults to false.
- `mPoint1`: Gets or sets the weld's point on the first body, in meters. Defaults to (0, 0, 0).
- `mPoint2`: Gets or sets the weld's point on the second body, in meters. Defaults to (0, 0, 0).
