# IImageDecoder

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IImageDecoder.hx`](../src/helix/platform/IImageDecoder.hx), `import helix.platform.IImageDecoder;`, extends `IPollable`

Defines image decoding from a file into 8-bit RGBA pixels.

It reads PNG, JPEG, BMP, TGA and GIF files, and a GIF's first frame only. The pixels are not premultiplied, and rows run top to bottom.

```haxe
function decode(encoded:haxe.io.Bytes, decoded:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function decodeForGpu(encoded:haxe.io.Bytes, decoded:IDecodedImage -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `decode`: Decodes a file, off the main thread where the platform can.
  - `encoded`: The file's bytes.
  - `decoded`: Receives the pixels, `width * height * 4` bytes, and the image's width and height.
  - `failed`: Receives why the file can't be read.

  One of `decoded` or `failed` is called once, on the main thread, never during this call.
- `decodeForGpu`: Decodes a file for the GPU, off the main thread where the platform can: in a page the browser's own decoded image, without a readback, which `IGraphics.createTextureFromImage` uploads as it is; natively the pixels.
  - `encoded`: The file's bytes.
  - `decoded`: Receives the image. The receiver disposes it once it is uploaded, or when it isn't required.
  - `failed`: Receives why the file can't be read.

  One of `decoded` or `failed` is called once, on the main thread, never during this call.
- `poll`: Delivers what finished on the platform's threads since the last poll. The application calls it once a frame.
- `dispose`: Closes the decoder. A decode still in progress finishes without calling back.
