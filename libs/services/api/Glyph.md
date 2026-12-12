# Glyph

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/fonts/Glyph.hx`](../src/helix/services/fonts/Glyph.hx), `import helix.services.fonts.Glyph;`

Represents one of a font's glyphs: where it is on the atlas, where it is located from the pen, and how far it moves the pen.

```haxe
function new(codepoint:Int, x:Int, y:Int, width:Int, height:Int, offsetX:Float, offsetY:Float, advance:Float)
final codepoint:Int
final x:Int
final y:Int
final width:Int
final height:Int
final offsetX:Float
final offsetY:Float
final advance:Float
```

- `new`: Creates a glyph.
  - `codepoint`: The character.
  - `x`: Its left edge on the atlas, in texels.
  - `y`: Its top edge on the atlas, in texels.
  - `width`: Its width on the atlas, in texels; 0 when the glyph doesn't have anything to draw.
  - `height`: Its height on the atlas, in texels.
  - `offsetX`: Its left edge from the pen, in pixels at the font's size.
  - `offsetY`: Its top edge from the baseline, in pixels at the font's size, down positive.
  - `advance`: How far the pen moves after it, in pixels at the font's size.
- `codepoint`: Gets the character.
- `x`: Gets its place on the atlas: left edge, in texels.
- `y`: Gets its top edge on the atlas, in texels.
- `width`: Gets its width on the atlas, in texels; 0 for a glyph that doesn't have anything to draw, such as a space.
- `height`: Gets its height on the atlas, in texels.
- `offsetX`: Gets its left edge from the pen, in pixels at the font's size.
- `offsetY`: Gets its top edge from the baseline, in pixels at the font's size, down positive: above the baseline it is negative.
- `advance`: Gets how far the pen moves after it, in pixels at the font's size.
