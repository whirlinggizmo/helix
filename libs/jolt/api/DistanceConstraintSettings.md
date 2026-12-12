# DistanceConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/DistanceConstraintSettings.hx`](../src/helix/jolt/DistanceConstraintSettings.hx), `import helix.jolt.DistanceConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint maintaining two points of two bodies within a range of distances: a rope, a rod, a spring.

```haxe
function new()
var mPoint1:RVec3
var mPoint2:RVec3
var mMinDistance:Float
var mMaxDistance:Float
var mLimitsSpringSettings:SpringSettings
```

- `new`: Creates the settings.
- `mPoint1`: Gets or sets the point on the first body, in meters. Defaults to (0, 0, 0).
- `mPoint2`: Gets or sets the point on the second body, in meters. Defaults to (0, 0, 0).
- `mMinDistance`: Gets or sets the shortest distance, in meters, or -1 for the distance when the constraint is created. Defaults to -1.
- `mMaxDistance`: Gets or sets the longest distance, in meters, or -1 for the distance when the constraint is created. Defaults to -1.
- `mLimitsSpringSettings`: Gets or sets the spring at the distances' limits. Rigid by default.
