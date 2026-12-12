# ConvexHullShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ConvexHullShapeSettings.hx`](../src/helix/jolt/ConvexHullShapeSettings.hx), `import helix.jolt.ConvexHullShapeSettings;`, extends `ConvexShapeSettings`

Represents what a convex hull is built from: the smallest convex shape around a set of points.

```haxe
function new()
var mPoints:Array<Vec3>
var mMaxConvexRadius:Float
var mHullTolerance:Float
```

- `new`: Creates the settings without any points.
- `mPoints`: Gets or sets the points, in meters.
- `mMaxConvexRadius`: Gets or sets the most the hull's edges are rounded, in meters. Defaults to 0.05.
- `mHullTolerance`: Gets or sets how far a point may be from the hull built, in meters. Defaults to 0.001.
