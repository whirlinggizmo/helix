# IDecodedImage

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IDecodedImage.hx`](../src/helix/platform/IDecodedImage.hx), `import helix.platform.IDecodedImage;`

Represents an image decoded for the GPU: what `IImageDecoder.decodeForGpu` returns and `IGraphics.createTextureFromImage` uploads, so a application draws a file without ever storing its pixels.

In a page it is the browser's decoded image (`bitmapHandle` names it), uploaded as it is. Natively it is the pixels. Either can return its pixels (`pixels`) when an application requires them after all, at the cost a page's readback has.

```haxe
var width(get, never):Int
var height(get, never):Int
var bitmapHandle(get, never):Int
function pixels():haxe.io.Bytes
function dispose():Void
```

- `width`: Gets its width, in pixels.
- `height`: Gets its height, in pixels.
- `bitmapHandle`: Gets the handle of the browser's decoded image in a page (an `ImageBitmap`, which `IGraphics.createTextureFromImage` uploads as it is), or 0 natively, where `pixels` contains the image, and once disposed.
- `pixels`: Returns its pixels, 8-bit RGBA with rows top to bottom, not premultiplied, `width * height * 4` bytes, created once and retained.
  - returns: The pixels.

  In a page they are read back from the bitmap through a canvas, which stores pixels premultiplied, so a partly transparent pixel may be read back a level or two off the file's value.
- `dispose`: Frees it: the bitmap closed, the pixels released. It isn't uploaded or read after this.
