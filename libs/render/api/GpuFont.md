# GpuFont

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/GpuFont.hx`](../src/helix/render/GpuFont.hx), `import helix.render.GpuFont;`
Types of other libraries it names: [`import helix.math.Vector2;`](../../math/api/Vector2.md), [`import helix.services.fonts.FontData;`](../../services/api/FontData.md).


Represents a font ready to draw: helix-services' `FontData` with its atlas on the GPU.

`Renderer.createFont` creates one, from a font helix-services' `Fonts` created; `Batch2d.drawText`, `Batch3d.drawText` and `TextLayout` use it; the application frees its atlas with `dispose`. A size is measured as the font's is, from its ascent to its descent; a font drawn at another size is scaled. Each batch's default shader draws a coverage atlas's alpha as it is stored, and a distance-field atlas's (helix-services' `FontData.kind` Distance) as a sharp edge at any size; a hard-edged font's atlas (Bitmap) is sampled nearest. An application's shader receives the kind as `fontKind`. Pairs of characters are kerned as the font's `FontData.kernings` specify them, unless a draw's `kerned` is false.

A character the font lacks is drawn, and measured, as the font's `?`, or else as its .notdef (`FontData.notdef`), and skipped when it doesn't have either, as raylib draws one; the first time each such character is met in a font, a warning is logged (helix-log, tag "render"). A control character the font lacks (a tab, a carriage return) is skipped, unwarned.

```haxe
final font:FontData
final atlas:Texture2d
var lineHeight(get, never):Float
function measureText(text:String, ?size:Float, ?letterSpacing:Float = 0., ?kerned:Bool = true, ?out:Vector2):Vector2
function dispose():Void
```

- `font`: Gets the font: its metrics and glyphs.
- `atlas`: Gets its atlas, as a texture: white, each glyph's coverage or distance as alpha.
- `lineHeight`: Gets the distance from one line's top to the next's at the font's size: its ascent, descent and line gap.
- `measureText`: Returns the size of text drawn on one line per line break, as `Batch2d.drawText` draws it.
  - `text`: The text.
  - `size`: Optional. The size it is drawn at; the font's own when omitted.
  - `letterSpacing`: Optional. Space added after each character, as `drawText` adds it; defaults to 0.
  - `kerned`: Optional. Whether pairs of characters are kerned as the font specifies them, as `drawText`'s `kerned`; defaults to true.
  - `out`: Optional. Set to the size; a new vector when omitted.
  - returns: The width of its widest line as x, and its lines' height as y, in the units it is drawn in.
- `dispose`: Frees the atlas on the GPU, after the frame being recorded when it contains a draw of it. A second call doesn't do anything.
