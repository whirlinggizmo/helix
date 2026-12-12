# BmFontFile

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/bmfont/BmFontFile.hx`](../src/helix/formats/bmfont/BmFontFile.hx), `import helix.formats.bmfont.BmFontFile;`

Represents a bitmap font read from AngelCode BMFont's text format (.fnt): its size and line metrics, its pages, glyphs and kerning pairs, in pixels.

`read` accepts the file's text and its path. The pages are images in files of their own, each path resolved against the .fnt file's directory, for the caller to load. Each line is a tag (`info`, `common`, `page`, `char`, `kerning`) and its `key=value` pairs, a value quoted when it contains spaces. Unknown tags and keys are skipped, and a key a line omits reads as 0. A distance-field font's line is read into `fieldType` and `distanceRange`: `distanceField fieldType=sdf distanceRange=4`, its names those of msdf-bmfont-xml's XML and JSON, or `sdf mode=sdf size=4`, as fontgen for Heaps writes it, its mode the field type and its size the range. BMFont's XML and binary formats aren't read.

```haxe
var font = BmFontFile.read(text, "fonts/title.fnt");
for (page in font.pages) load(page.path);
```

```haxe
static function read(text:String, path:String):BmFontFile
final face:String
final size:Int
final lineHeight:Int
final base:Int
final scaleWidth:Int
final scaleHeight:Int
final fieldType:String
final distanceRange:Int
final pages:Array<BmFontPage>
final chars:Array<BmFontChar>
final kernings:Array<BmFontKerning>
```

- `read`: Reads a BMFont text file.
  - `text`: The file's text.
  - `path`: The file's path, against whose directory its pages' paths are resolved.
  - returns: The font.
  - throws `String`: It is not BMFont's text format (it doesn't have a `common` line, or is BMFont's XML or binary format), or a number in it isn't one.
- `face`: Gets the font's face name, `info`'s `face`: empty when the file doesn't have one.
- `size`: Gets the size the font was created at, `info`'s `size`, in pixels: negative when it is the glyphs' cell height rather than the em's.
- `lineHeight`: Gets the distance from one line's top to the next's, `common`'s `lineHeight`, in pixels.
- `base`: Gets the distance from a line's top to its baseline, `common`'s `base`, in pixels.
- `scaleWidth`: Gets the width of each page's image, `common`'s `scaleW`, in pixels.
- `scaleHeight`: Gets the height of each page's image, `common`'s `scaleH`, in pixels.
- `fieldType`: Gets what the font's glyphs contain when they are distance fields, `distanceField`'s `fieldType` or `sdf`'s `mode`: "sdf" for signed distances, "psdf" for pseudo-distances in one channel, "msdf" or "mtsdf" for distances in several channels. Empty for a font without either line, whose glyphs are coverage.
- `distanceRange`: Gets the span of a distance field's values, `distanceField`'s `distanceRange` or `sdf`'s `size`, in pixels: the distance from the outline to the field's lowest value plus the distance to its highest. 0 for a font without either line.
- `pages`: Gets the font's pages, in the file's order.
- `chars`: Gets the font's glyphs, in the file's order.
- `kernings`: Gets the font's kerning pairs, in the file's order: empty when it doesn't have any.
