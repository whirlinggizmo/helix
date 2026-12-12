# TextLayout

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/TextLayout.hx`](../src/helix/render/TextLayout.hx), `import helix.render.TextLayout;`

Represents text laid out in lines: broken at line breaks and, with a width, wrapped between words, each line aligned in its box.

It is created once and retained while its text stays the same, so a paragraph is laid out once, not each frame; assigning a property lays it out again the next time it is measured or drawn. `Batch2d.drawTextLayout` draws it. Lines wrap where a space is, the spaces at the end of a line not counted in its width; a word wider than the box is broken between its characters.

```haxe
var story = new TextLayout(font, "A long paragraph...", 18);
story.maxWidth = 300;
story.align = Center;
batch.drawTextLayout(story, 20, 40);
var below = 40 + story.height;
```

```haxe
function new(font:GpuFont, ?text:String = "", ?size:Float)
var font(default, set):GpuFont
var text(default, set):String
var size(default, set):Float
var maxWidth(default, set):Float
var align(default, set):TextAlign
var lineSpacing(default, set):Float
var letterSpacing(default, set):Float
var kerned(default, set):Bool
var width(get, never):Float
var height(get, never):Float
var lineCount(get, never):Int
```

- `new`: Creates a layout of text in a font.
  - `font`: The font.
  - `text`: Optional. The text; defaults to empty.
  - `size`: Optional. The size it is drawn at; the font's own when omitted.
- `font`: Gets or sets the font.
- `text`: Gets or sets the text.
- `size`: Gets or sets the size it is drawn at, as the font's size is measured, in the units it is drawn in.
- `maxWidth`: Gets or sets the width of its box, past which lines wrap: 0 when there isn't one, so lines break at line breaks alone. 0 until set; below 0 is clamped to 0.
- `align`: Gets or sets where each line is positioned across the box: Left until set.
- `lineSpacing`: Gets or sets the distance from one line's top to the next's, as a multiple of the font's line height at `size`: 1 until set.
- `letterSpacing`: Gets or sets the space added after each character, in the units it is drawn in, as `Batch2d.drawText`'s `letterSpacing`: 0 until set.
- `kerned`: Gets or sets a value indicating whether pairs of characters are kerned as the font specifies them, as `Batch2d.drawText`'s `kerned`: true until set. raylib's `DrawTextEx` doesn't kern.
- `width`: Gets the width of its widest line, in the units it is drawn in.
- `height`: Gets the height of its lines, from the first's top to the last's bottom.
- `lineCount`: Gets the number of lines, wrapped and broken; 1 for empty text.
