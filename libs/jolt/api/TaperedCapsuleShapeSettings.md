# TaperedCapsuleShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/TaperedCapsuleShapeSettings.hx`](../src/helix/jolt/TaperedCapsuleShapeSettings.hx), `import helix.jolt.TaperedCapsuleShapeSettings;`, extends `ConvexShapeSettings`

Represents what a tapered capsule is built from: a capsule along y whose ends are spheres of different radii.

```haxe
function new(inHalfHeightOfTaperedCylinder:Float, inTopRadius:Float, inBottomRadius:Float)
var mHalfHeightOfTaperedCylinder:Float
var mTopRadius:Float
var mBottomRadius:Float
```

- `new`: Creates the settings.
  - `inHalfHeightOfTaperedCylinder`: Half the height between the ends' centers, in meters.
  - `inTopRadius`: The top end's radius, in meters.
  - `inBottomRadius`: The bottom end's radius, in meters.
- `mHalfHeightOfTaperedCylinder`: Gets or sets half the height between the ends' centers, in meters.
- `mTopRadius`: Gets or sets the top end's radius, in meters.
- `mBottomRadius`: Gets or sets the bottom end's radius, in meters.
