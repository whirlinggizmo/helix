# HeightFieldShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/HeightFieldShapeSettings.hx`](../src/helix/jolt/HeightFieldShapeSettings.hx), `import helix.jolt.HeightFieldShapeSettings;`, extends `ShapeSettings`

Represents what a height field is built from: a square grid of heights, for terrain. The grid lies along x and z, a sample's place being `mOffset + mScale * (x, height, z)`.

```haxe
function new()
var mOffset:Vec3
var mScale:Vec3
var mSampleCount:Int
var mHeightSamples:Array<Float>
var mBlockSize:Int
var mBitsPerSample:Int
```

- `new`: Creates the settings without any samples.
- `mOffset`: Gets or sets where the grid's first sample is, in meters. Defaults to (0, 0, 0).
- `mScale`: Gets or sets the size of a step between samples along x and z, and the scale of a height along y. Defaults to (1, 1, 1).
- `mSampleCount`: Gets or sets the number of samples along each side of the grid.
- `mHeightSamples`: Gets or sets the heights, row by row along x, `mSampleCount` squared of them. `HeightFieldShapeConstantValues.cNoCollisionValue` produces a hole.
- `mBlockSize`: Gets or sets the size of a block of samples, 2 to 8. Defaults to 2.
- `mBitsPerSample`: Gets or sets the bits a height is stored in, 1 to 8. Defaults to 8.
