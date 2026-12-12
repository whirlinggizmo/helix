# BmFontPage

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/bmfont/BmFontPage.hx`](../src/helix/formats/bmfont/BmFontPage.hx), `import helix.formats.bmfont.BmFontPage;`

Represents one page of a BMFont: an image containing some of its glyphs, named by its id.

```haxe
final id:Int
final path:String
```

- `id`: Gets the page's id, by which a glyph names the page it is on (`BmFontChar.page`).
- `path`: Gets the path of the page's image, resolved against the .fnt file's directory.
