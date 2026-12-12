# BmFontChar

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/bmfont/BmFontChar.hx`](../src/helix/formats/bmfont/BmFontChar.hx), `import helix.formats.bmfont.BmFontChar;`

Represents one glyph of a BMFont: where it is on its page, and how it is placed and advanced, in pixels.

```haxe
final id:Int
final x:Int
final y:Int
final width:Int
final height:Int
final xOffset:Int
final yOffset:Int
final xAdvance:Int
final page:Int
final channel:Int
```

- `id`: Gets the glyph's character: its Unicode codepoint (or its code in the font's charset when not Unicode).
- `x`: Gets the left of the glyph's rectangle on its page, in pixels.
- `y`: Gets the top of the glyph's rectangle on its page, in pixels, y down.
- `width`: Gets the width of the glyph's rectangle on its page, in pixels.
- `height`: Gets the height of the glyph's rectangle on its page, in pixels.
- `xOffset`: Gets how far right of the pen the rectangle is drawn, in pixels.
- `yOffset`: Gets how far below the line's top the rectangle is drawn, in pixels, y down.
- `xAdvance`: Gets how far the pen moves right after the glyph, in pixels.
- `page`: Gets the id of the page the glyph is on (`BmFontPage.id`).
- `channel`: Gets the color channels the glyph is in: 1 blue, 2 green, 4 red, 8 alpha, 15 all four.
