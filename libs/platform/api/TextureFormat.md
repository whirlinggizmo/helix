# TextureFormat

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/TextureFormat.hx`](../src/helix/platform/TextureFormat.hx), `import helix.platform.TextureFormat;`

Specifies the format of a texture's texels.

The 8-bit and compressed formats contain sRGB values. The compressed formats store 4x4 blocks of 16 bytes, and only some GPUs sample them (`IGraphics.canSample`).

- `TextureFormat.Rgba8`: Four bytes a texel, rows top first.
- `TextureFormat.Bc7`: BC7 (BPTC), compressed, for desktop GPUs.
- `TextureFormat.Astc4x4`: ASTC 4x4, compressed, for phone GPUs.
- `TextureFormat.Etc2Rgba8`: ETC2 RGBA8 with EAC alpha, compressed, for older phone GPUs.
- `TextureFormat.Rgba16f`: RGBA half floats (IEEE binary16, little-endian), 8 bytes a texel, rows top first.

```haxe
function levelBytes(width:Int, height:Int):Int
function toString():String
```

- `levelBytes`: Returns the byte size of one level of a texture in this format.
  - `width`: The level's width, in texels.
  - `height`: The level's height, in texels; for a cube, one face's.
  - returns: The level's size, in bytes.
- `toString`: Returns the value's name as written (Rgba8, Bc7): what Std.string, interpolation and trace show.
