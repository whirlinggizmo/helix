# StbFontRasterizerAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/fontrasterizer/stb/StbFontRasterizerAdapter.hx`](../src/helix/platform/adapters/fontrasterizer/stb/StbFontRasterizerAdapter.hx), `import helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter;`, implements `IFontRasterizer`

Provides `IFontRasterizer` natively over stb_truetype, each rasterize on a worker thread.

stb_truetype doesn't check what it reads, so the font's tables are first read by helix-formats' `TrueTypeTables`, as the canvas adapter reads them: bytes that aren't a font, or a font whose tables lie outside its bytes, fail with the same message.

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
- `dispose`: Closes the rasterizer and every font it opened: a rasterize still running on its worker finishes, and its result is discarded.
