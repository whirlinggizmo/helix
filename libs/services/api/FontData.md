# FontData

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/fonts/FontData.hx`](../src/helix/services/fonts/FontData.hx), `import helix.services.fonts.FontData;`

Represents a font: its kind, its metrics, its glyphs, the atlas they are drawn from, and its kerning pairs.

`Fonts` creates one from a font file, or from glyph images (`Fonts.packFont`). An application or an engine layer that has a font's atlas and glyphs of its own (raylib's default font) constructs one.

```haxe
function new(kind:FontKind, size:Float, ascent:Float, descent:Float, lineGap:Float, atlas:ImageData, glyphs:Array<Glyph>, ?kernings:Array<Kerning>, ?notdef:Glyph)
final kind:FontKind
final size:Float
final ascent:Float
final descent:Float
final lineGap:Float
final atlas:ImageData
final glyphs:Array<Glyph>
final notdef:Null<Glyph>
var kernings(get, never):Array<Kerning>
function getGlyph(codepoint:Int):Null<Glyph>
function getKerning(first:Int, second:Int):Float
```

- `new`: Creates a font from its atlas and its glyphs' places on it.
  - `kind`: What its glyphs contain.
  - `size`: The pixel height of a line from its ascent to its descent.
  - `ascent`: How far the tallest glyphs rise above the baseline, in pixels.
  - `descent`: How far the lowest fall below it, in pixels, negative.
  - `lineGap`: The space between one line's descent and the next line's ascent, in pixels.
  - `atlas`: The atlas: white, each glyph's coverage or distance as alpha.
  - `glyphs`: The glyphs, each its place on the atlas.
  - `kernings`: Optional. The kerning pairs; the font doesn't have any when omitted.
  - `notdef`: Optional. The glyph drawn for a character the font lacks, also among `glyphs`; the font doesn't have one when omitted.
- `kind`: Gets what its glyphs contain: coverage, hard-edged coverage, or signed distances, as it was created.
- `size`: Gets the size it was created at: the pixel height of a line from its ascent to its descent.
- `ascent`: Gets how far the tallest glyphs rise above the baseline, in pixels.
- `descent`: Gets how far the lowest glyphs fall below it, in pixels, negative.
- `lineGap`: Gets the space a line reserves below its descent before the next line's ascent, in pixels.
- `atlas`: Gets the atlas: white, each glyph's coverage (or distance) as alpha, rows top to bottom.
- `glyphs`: Gets the glyphs, in the order their characters were requested; a character the font lacks doesn't have one.
- `notdef`: Gets the glyph the font draws for a character it lacks, its .notdef: a BMFont's invalid-character glyph (character -1, also among `glyphs`); null when the font doesn't have one, as a TrueType font loaded by `Fonts.load` doesn't.
- `kernings`: Gets the kerning pairs: a TrueType font's between the characters it was created with, from its `GPOS` pair adjustments or else its `kern` table; a BMFont's from its .fnt. Empty for a font without any.
- `getGlyph`: Returns a character's glyph.
  - `codepoint`: The character.
  - returns: Its glyph, or null when the font doesn't have one.
- `getKerning`: Returns how far the pen moves between two characters beyond the first's advance, from `kernings`.
  - `first`: The first character.
  - `second`: The character following it.
  - returns: The amount, in pixels at the font's size: negative to close up, 0 for a pair the font doesn't kern.
