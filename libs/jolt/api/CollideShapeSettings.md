# CollideShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/CollideShapeSettings.hx`](../src/helix/jolt/CollideShapeSettings.hx), `import helix.jolt.CollideShapeSettings;`

Represents how a shape overlap is tested.

```haxe
function new()
var mMaxSeparationDistance:Float
var mBackFaceMode:EBackFaceMode
```

- `new`: Creates the default settings.
- `mMaxSeparationDistance`: Gets or sets the distance apart at which shapes still count as touching, in meters. Defaults to 0.
- `mBackFaceMode`: Gets or sets whether a mesh's triangle is hit from behind. Defaults to `EBackFaceMode_IgnoreBackFaces`.
