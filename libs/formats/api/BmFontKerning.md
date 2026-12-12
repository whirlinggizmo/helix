# BmFontKerning

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/bmfont/BmFontKerning.hx`](../src/helix/formats/bmfont/BmFontKerning.hx), `import helix.formats.bmfont.BmFontKerning;`

Represents one kerning pair of a BMFont: how far the pen moves when one glyph follows another.

```haxe
final first:Int
final second:Int
final amount:Int
```

- `first`: Gets the first glyph's character (`BmFontChar.id`).
- `second`: Gets the second glyph's character, the one following the first (`BmFontChar.id`).
- `amount`: Gets how far the pen moves right, in pixels, after the first glyph's advance and before the second: negative to close up.
