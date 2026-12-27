# Text2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Text2d.hx`](../src/helix/gyre/Text2d.hx), `import helix.gyre.Text2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.services.fonts.FontData;`](../../../libs/services/api/FontData.md).


Represents one or more lines of text in a 2D layer: a name over a character, a damage number, a sign.

The text is laid out in a box, as a `UiLabel` is: lines are broken at line breaks and, with a wrap width, wrapped between words, a word wider than the wrap width broken between its characters, and each line placed across the box by `alignment`. A character the font lacks is drawn as its `?`. The box is placed at its anchor and turns about it, its sizes in the layer's units, which the node's scale multiplies. The text is laid out again only when its text, its font, its size or its wrap width changes, and not when it moves.

The text is scaled by `size`, the node's scale and the camera's zoom. A TrueType font (`Resources.loadFontData`) is sharp at any scale, unless its node is stretched, as its glyphs are rasterized at the size they are drawn at. A distance-field font is sharp at any scale, and the built-in font's pixels stay sharp squares. Another baked font is sharpest at the size it was baked at. Texts of one font next to each other in the draw order are drawn in one draw, and a text outside the camera's view isn't drawn.

The text uses its font's resource while the font is assigned, and the use ends when the text is disposed. While its font loads, the text isn't drawn and its size is 0. After the font's load failed, the text is drawn in the built-in font in magenta.

```haxe
function new(text:String, ?fontHandle:ResourceHandle<FontData>)
var text(default, set):String
var fontHandle(default, set):ResourceHandle<FontData>
var size(default, set):Float
var color:Int
var wrapWidth(default, set):Float
var alignment(default, set):Float
var anchorX(default, set):Float
var anchorY(default, set):Float
var width(get, never):Float
var height(get, never):Float
```

- `new`: Creates a text.
  - `text`: The text.
  - `fontHandle`: Optional. The font's handle, from `Resources.loadBmFontData` or `loadFontData`. The application's `defaultFontHandle` is used when omitted.
- `text`: Gets or sets the text. A new line is started at each line break. Null is replaced by an empty string.
- `fontHandle`: Gets or sets the font, or `ResourceHandle.none` for the application's `defaultFontHandle`. The text retains it.
- `size`: Gets or sets the height of a line from the font's ascent to its descent, in the layer's units. 0 by default, which draws the font at the size it was created at, and the built-in font 20 units high. A negative value is clamped to 0.
- `color`: Gets or sets the text's color, `0xAARRGGBB`. White by default.
- `wrapWidth`: Gets or sets the width that text is wrapped at, in the layer's units. 0 by default. At 0, text isn't wrapped. A negative value is clamped to 0.
- `alignment`: Gets or sets where each line is placed across the box's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the right. 0 by default.
- `anchorX`: Gets or sets the anchor, the point of the text's box placed at the node's position and turned about, from 0 to 1 across its width, clamped. 0.5 by default, the middle. 0 is the left edge.
- `anchorY`: Gets or sets the anchor, the point of the text's box placed at the node's position and turned about, from 0 to 1 down its height, clamped. 0.5 by default, the middle. 0 is the top edge.
- `width`: Gets the width of the text's box, in the layer's units: the wrap width when it is set, the widest line's otherwise. 0 while the font loads.
- `height`: Gets the height of the text's box, in the layer's units: from the first line's top to the last line's bottom. 0 while the font loads.
