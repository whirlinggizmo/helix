# RayCastSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/RayCastSettings.hx`](../src/helix/jolt/RayCastSettings.hx), `import helix.jolt.RayCastSettings;`

Represents how a ray cast treats faces and solids.

```haxe
function new()
var mBackFaceModeTriangles:EBackFaceMode
var mBackFaceModeConvex:EBackFaceMode
var mTreatConvexAsSolid:Bool
function SetBackFaceMode(inBackFaceMode:EBackFaceMode):Void
```

- `new`: Creates the default settings.
- `mBackFaceModeTriangles`: Gets or sets whether a mesh's triangle is hit from behind. Defaults to `EBackFaceMode_IgnoreBackFaces`.
- `mBackFaceModeConvex`: Gets or sets whether a convex shape is hit from inside, at its far side. Defaults to `EBackFaceMode_IgnoreBackFaces`.
- `mTreatConvexAsSolid`: Gets or sets a value indicating whether a ray starting inside a convex shape hits it at its origin. Defaults to true.
- `SetBackFaceMode`: Sets both back face modes.
  - `inBackFaceMode`: The mode.
