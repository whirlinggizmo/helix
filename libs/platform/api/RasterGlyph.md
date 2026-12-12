# RasterGlyph

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/RasterGlyph.hx`](../src/helix/platform/RasterGlyph.hx), `import helix.platform.RasterGlyph;`

Represents one glyph from `IFontRasterizer.rasterize`: its bitmap, where it is positioned, and how far it moves the pen.

- `width:Int`: The bitmap's width, in pixels; 0 for a glyph without an outline, such as a space.
- `pixels:haxe.io.Bytes`: The bitmap, `width * height` bytes, rows top to bottom: coverage, 0 to 255, or signed distances.
- `offsetY:Int`: The bitmap's top edge from the baseline, in pixels, down positive: above the baseline it is negative.
- `offsetX:Int`: The bitmap's left edge from the pen, in pixels.
- `height:Int`: The bitmap's height, in pixels.
- `found:Bool`: Whether the font has a glyph for it. When it doesn't, the bitmap is empty and the advance 0.
- `codepoint:Int`: The codepoint requested.
- `advance:Float`: How far the pen moves after the glyph, in pixels.
