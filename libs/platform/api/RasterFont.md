# RasterFont

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/RasterFont.hx`](../src/helix/platform/RasterFont.hx), `import helix.platform.RasterFont;`

Represents the glyphs `IFontRasterizer.rasterizeOpened` returns, with the font's metrics at their size.

- `lineGap:Float`: The gap between one line's descent and the next line's ascent, in pixels.
- `glyphs:Array<RasterGlyph>`: A glyph for each codepoint requested, in their order.
- `descent:Float`: The font's descent, in pixels below the baseline, negative.
- `ascent:Float`: The font's ascent, in pixels above the baseline.
