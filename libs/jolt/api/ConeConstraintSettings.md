# ConeConstraintSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ConeConstraintSettings.hx`](../src/helix/jolt/ConeConstraintSettings.hx), `import helix.jolt.ConeConstraintSettings;`, extends `TwoBodyConstraintSettings`

Represents a constraint attaching a point of one body to another, the second body's axis constrained within a cone about the first's: a shoulder.

```haxe
function new()
var mPoint1:RVec3
var mTwistAxis1:Vec3
var mPoint2:RVec3
var mTwistAxis2:Vec3
var mHalfConeAngle:Float
```

- `new`: Creates the settings.
- `mPoint1`: Gets or sets the point on the first body, in meters. Defaults to (0, 0, 0).
- `mTwistAxis1`: Gets or sets the cone's axis on the first body. Defaults to (1, 0, 0).
- `mPoint2`: Gets or sets the point on the second body, in meters. Defaults to (0, 0, 0).
- `mTwistAxis2`: Gets or sets the axis on the second body constrained in the cone. Defaults to (1, 0, 0).
- `mHalfConeAngle`: Gets or sets half the cone's angle, in radians, 0 to pi. Defaults to 0.
