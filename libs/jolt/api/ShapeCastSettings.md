# ShapeCastSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ShapeCastSettings.hx`](../src/helix/jolt/ShapeCastSettings.hx), `import helix.jolt.ShapeCastSettings;`

Represents how a shape cast treats faces.

```haxe
function new()
var mBackFaceModeTriangles:EBackFaceMode
var mBackFaceModeConvex:EBackFaceMode
var mReturnDeepestPoint:Bool
```

- `new`: Creates the default settings.
- `mBackFaceModeTriangles`: Gets or sets whether a mesh's triangle is hit from behind. Defaults to `EBackFaceMode_IgnoreBackFaces`.
- `mBackFaceModeConvex`: Gets or sets whether a convex shape is hit from inside. Defaults to `EBackFaceMode_IgnoreBackFaces`.
- `mReturnDeepestPoint`: Gets or sets a value indicating whether a shape that starts overlapping returns its deepest point. Defaults to false.
