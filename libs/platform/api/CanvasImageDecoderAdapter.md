# CanvasImageDecoderAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/imagedecoder/canvas/CanvasImageDecoderAdapter.hx`](../src/helix/platform/adapters/imagedecoder/canvas/CanvasImageDecoderAdapter.hx), `import helix.platform.adapters.imagedecoder.canvas.CanvasImageDecoderAdapter;`, implements `IImageDecoder`

Provides `IImageDecoder` in a page over its own decoder (`createImageBitmap`, without color conversion or premultiplying).

`decodeForGpu` returns the bitmap itself, which the graphics adapter uploads as it is. `decode` reads it back through an `OffscreenCanvas`, which stores pixels premultiplied, so a partly transparent pixel may be read back a level or two off the file's value.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, decoded:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function decodeForGpu(encoded:haxe.io.Bytes, decoded:IDecodedImage -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder.
- `poll`: Doesn't do anything: the page's promises already resolve on the main thread.
