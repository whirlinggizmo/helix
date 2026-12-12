# PointConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/PointConstraintSettings.hx`](../src/helix/jolt/PointConstraintSettings.hx), `import helix.jolt.PointConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint attaching a point of one body to a point of another, the bodies free to turn: a ball joint.

```haxe
function new()
var mPoint1:RVec3
var mPoint2:RVec3
```

- `new`: Creates the settings.
- `mPoint1`: Gets or sets the point on the first body, in meters. Defaults to (0, 0, 0).
- `mPoint2`: Gets or sets the point on the second body, in meters. Defaults to (0, 0, 0).
