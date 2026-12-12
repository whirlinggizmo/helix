# ColorSpace

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/ColorSpace.hx`](../src/helix/render/ColorSpace.hx), `import helix.render.ColorSpace;`

Specifies how a texture's texels are read by helix-render's own shaders: as sRGB colors, decoded to linear light, or as linear values.

- `ColorSpace.Auto`: As the slot it is used in: sRGB in a color slot (base color, emissive, a sprite's or a glyph's texture), linear in a data slot (normal, metallic-roughness, occlusion, alpha, light).
- `ColorSpace.Srgb`: sRGB colors, decoded to linear light wherever it is used.
- `ColorSpace.Linear`: Linear values, read as they are wherever it is used.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Auto, Srgb): what Std.string, interpolation and trace show.
