# FontKind

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/fonts/FontKind.hx`](../src/helix/services/fonts/FontKind.hx), `import helix.services.fonts.FontKind;`

Specifies what a font's glyphs contain (`FontData.kind`). `Fonts.load` and `rasterize` create Coverage, `loadBitmap` and `rasterizeBitmap` Bitmap, and `loadDistanceField` and `rasterizeDistanceField` Distance. `loadBmFont` creates Coverage, or Distance for a BMFont with an sdf distance field. `packFont` and a `FontData` an application creates contain what they are provided.

- `FontKind.Coverage`: Antialiased coverage: each texel how much of it the glyph covers.
- `FontKind.Bitmap`: Coverage produced hard-edged: each texel covered or not, for pixel fonts drawn at their own size.
- `FontKind.Distance`: Signed distances to the outline, sharp at any size through a distance-field shader: 128 on the outline, 64 a texel, a range of 4 texels. A rasterized glyph has 4 texels of padding around it. A BMFont's glyph has the padding its tool wrote.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Coverage, Bitmap): what Std.string, interpolation and trace show.
