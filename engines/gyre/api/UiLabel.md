# UiLabel

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiLabel.hx`](../src/helix/gyre/UiLabel.hx), `import helix.gyre.UiLabel;`, extends `UiNode`
Types of other libraries it names: [`import helix.services.fonts.FontData;`](../../../libs/services/api/FontData.md).


Represents one or more lines of text. Its size follows its text, unless `wrapWidth` is set.

The text is laid out again only when its text, its font or its wrap width changes. Lines are broken at line breaks and, with a wrap width, wrapped between words, and a word wider than the wrap width is broken between its characters. A character the font lacks is drawn as its `?`. The label uses its font's resource while the font is assigned. While its font loads, the label isn't drawn. After the font's load failed, the label is drawn in the built-in font in magenta, so the failure stands out.

```haxe
function new(text:String, ?fontHandle:ResourceHandle<FontData>)
var text(get, set):String
var fontHandle(get, set):ResourceHandle<FontData>
var color:Int
var wrapWidth(get, set):Float
var alignment(default, set):Float
```

- `new`: Creates a label.
  - `text`: The text.
  - `fontHandle`: Optional. The font's handle, from `Resources.loadBmFontData` or `loadFontData`. A built-in font at 20 design pixels is used when omitted.
- `text`: Gets or sets the text. A new line is started at each line break.
- `fontHandle`: Gets or sets the font.
- `color`: Gets or sets the text's color, `0xAARRGGBB`. White by default.
- `wrapWidth`: Gets or sets the width that text is wrapped at, in design pixels. 0 by default. At 0, text isn't wrapped.
- `alignment`: Gets or sets where each line is placed across the label's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the right. 0 by default.
