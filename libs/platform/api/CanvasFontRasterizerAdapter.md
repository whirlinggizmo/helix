# CanvasFontRasterizerAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/fontrasterizer/canvas/CanvasFontRasterizerAdapter.hx`](../src/helix/platform/adapters/fontrasterizer/canvas/CanvasFontRasterizerAdapter.hx), `import helix.platform.adapters.fontrasterizer.canvas.CanvasFontRasterizerAdapter;`, implements `IFontRasterizer`

Provides `IFontRasterizer` in a page: the font loaded as a `FontFace` and its glyphs drawn with `fillText` on an `OffscreenCanvas`.

What stb_truetype reads from the font's tables is read here the same way (helix-formats' `TrueTypeTables`): the metrics, which glyphs it has, the advances, and a TrueType glyph's box, so glyphs are placed and sized as natively. The pixels are the browser's: coverage may differ by a level or so at a glyph's edges, and an OpenType glyph with CFF outlines is boxed by what the canvas measures. Signed distances are computed from the glyph drawn 8 times larger, by a distance transform, within about a sixteenth of a pixel of stb_truetype's.

```haxe
function new()
function rasterize(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function rasterizeDistanceField(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function openFont(encoded:haxe.io.Bytes, opened:(font:Int) -> Void, failed:String -> Void):Void
function rasterizeOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function rasterizeDistanceFieldOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function closeFont(font:Int):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the rasterizer.
- `poll`: Doesn't do anything: the page's promises already resolve on the main thread.
- `dispose`: Closes the rasterizer and every font it opened.
