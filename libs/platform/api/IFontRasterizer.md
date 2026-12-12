# IFontRasterizer

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IFontRasterizer.hx`](../src/helix/platform/IFontRasterizer.hx), `import helix.platform.IFontRasterizer;`, extends `IPollable`

Defines rasterizing a TrueType or OpenType font's glyphs at a size, as 8-bit coverage or signed distances.

Sizes and metrics are stb_truetype's: the size is the font's pixel height (its ascent minus its descent), and every length is in pixels at that size. Bytes that aren't a TrueType or OpenType font, or a font whose tables lie outside its bytes, are reported through `failed`, the message starting with the call ("Font rasterize failed: ", "Font open failed: ").

```haxe
function rasterize(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function rasterizeDistanceField(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function openFont(encoded:haxe.io.Bytes, opened:(font:Int) -> Void, failed:String -> Void):Void
function rasterizeOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function rasterizeDistanceFieldOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function closeFont(font:Int):Void
function poll():Void
function dispose():Void
```

- `rasterize`: Rasterizes glyphs as 8-bit coverage, off the main thread where the platform can.
  - `encoded`: The font file's bytes, TTF or OTF; the first font of a collection is not read.
  - `size`: The pixel height.
  - `codepoints`: The glyphs requested.
  - `rasterized`: Receives a glyph for each codepoint, in their order, and the font's ascent, descent (below the baseline, negative) and line gap.
  - `failed`: Receives why the font can't be read.

  One of `rasterized` or `failed` is called once, on the main thread, never during this call.
- `rasterizeDistanceField`: Rasterizes glyphs as signed distances to their outlines, off the main thread where the platform can.
  - `encoded`: The font file's bytes, TTF or OTF; the first font of a collection is not read.
  - `size`: The pixel height.
  - `codepoints`: The glyphs requested.
  - `rasterized`: Receives a glyph for each codepoint, in their order, and the font's ascent, descent (below the baseline, negative) and line gap.
  - `failed`: Receives why the font can't be read.

  A glyph has 4 pixels of padding around its outline; a pixel on the outline is 128, and each pixel inside is 64 more, each outside 64 less, clamped to 0 and 255. One of `rasterized` or `failed` is called once, on the main thread, never during this call.
- `openFont`: Opens a font, so its glyphs are rasterized during a call (`rasterizeOpened`, `rasterizeDistanceFieldOpened`) at any size. A page opens a font only asynchronously, the browser loading the font as a face.
  - `encoded`: The font file's bytes, TTF or OTF; the first font of a collection is not read.
  - `opened`: Receives the opened font, until `closeFont`.
  - `failed`: Receives why the font can't be read.

  One of `opened` or `failed` is called once, on the main thread, never during this call.
- `rasterizeOpened`: Returns an opened font's glyphs as 8-bit coverage, rasterized on the main thread during the call, as `rasterize` returns them.
  - `font`: The font, from `openFont`.
  - `size`: The pixel height.
  - `codepoints`: The glyphs requested.
  - returns: A glyph for each codepoint, in their order, and the font's metrics at the size.
- `rasterizeDistanceFieldOpened`: Returns an opened font's glyphs as signed distances to their outlines, rasterized on the main thread during the call, as `rasterizeDistanceField` returns them.
  - `font`: The font, from `openFont`.
  - `size`: The pixel height.
  - `codepoints`: The glyphs requested.
  - returns: A glyph for each codepoint, in their order, and the font's metrics at the size.
- `closeFont`: Closes a font `openFont` opened. Its id then doesn't belong to any font.
  - `font`: The font.
- `poll`: Delivers what finished on the platform's threads since the last poll. The application calls it once a frame.
- `dispose`: Closes the rasterizer. A rasterize still in progress finishes without calling back.
