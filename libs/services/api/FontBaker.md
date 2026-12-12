# FontBaker

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/tools/FontBaker.hx`](../src/helix/services/tools/FontBaker.hx), `import helix.services.tools.FontBaker;`

Provides a build-time macro that bakes a TrueType or OpenType font into BMFont files, so the application reads the font without a font rasterizer (`Fonts.loadBmFont`, Gyre's `Resources.loadBmFontData`).

At each size, a `.fnt` in BMFont's text format and one gray PNG page are written, named `<name>-<size>`. The glyphs are the native runtime's: rasterized by helix-platform's stb_truetype adapter and packed by `Fonts.packFont`, as `Fonts.load` packs them in a native application. Each font is then read back through `Fonts.loadBmFont` and compared with what was packed, glyph by glyph and texel by texel, and a difference fails the build. The `.fnt` contains whole pixels: each glyph's advance and the kerning pairs are rounded, and the line gap is omitted.

`bake` is called once for each font in the application's code, and executes while the application builds, for any target. The baker is a native application, built with hxcpp into the user's cache the first time, so hxcpp and its C++ compiler are required. A font is baked again only when the font file, the sizes or the options change, or a file the baker writes is missing.

```haxe
FontBaker.bake("fonts/ui.ttf", "assets/fonts", [20, 32]);
```

```haxe
static macro function bake(font:String, directory:String, sizes:Array<Int>, ?options:FontBakeOptions):Void
```

- `bake`: Bakes a font at each size into the directory, while the application builds.
  - `font`: The `.ttf` or `.otf` file, relative to where the build executes.
  - `directory`: The directory the files are written to, relative to where the build executes. Created when missing.
  - `sizes`: The sizes in pixels, each the font's ascent to its descent, as `Fonts.load`'s size.
  - `options`: Optional. The files' name, the characters, and signed distances, as `FontBakeOptions` has them; when omitted, every option is at its default.

  The build fails when the font isn't a TrueType or OpenType font, a size is under 1, a codepoint range is malformed, hxcpp's build of the baker fails, or a baked font reads back otherwise.
