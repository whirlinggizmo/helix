# GifFrame

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gif/GifFrame.hx`](../src/helix/formats/gif/GifFrame.hx), `import helix.formats.gif.GifFrame;`

Represents one frame of a GIF file as the file writes it: its rectangle of the screen, its color indices and color table, and its graphic control block's transparency, disposal and delay.

`GifFile.computeFrames` draws the frames onto the screen in turn, as a viewer displays them.

```haxe
final x:Int
final y:Int
final width:Int
final height:Int
final interlaced:Bool
final colors:Array<Int>
final indices:haxe.io.Bytes
final transparentIndex:Int
final disposal:GifDisposal
final delay:Float
```

- `x`: Gets the rectangle's left edge, in pixels from the screen's left.
- `y`: Gets the rectangle's top edge, in pixels from the screen's top.
- `width`: Gets the rectangle's width, in pixels.
- `height`: Gets the rectangle's height, in pixels.
- `interlaced`: Gets a value indicating whether the file stores the rows interlaced. `indices` contains them in order either way.
- `colors`: Gets the color table the frame's pixels are drawn from: its own, or else the file's global one. Each color is `0xFFRRGGBB`.
- `indices`: Gets the color index of each pixel, a byte each, rows top first, `width * height` bytes. An index past the color table's end is as the file writes it.
- `transparentIndex`: Gets the index whose pixels aren't drawn, or -1 when every pixel is drawn.
- `disposal`: Gets what becomes of the rectangle before the next frame is drawn.
- `delay`: Gets how long the frame is displayed before the next, in seconds: the file's hundredths of a second. 0 when the file doesn't have one.
