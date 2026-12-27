# Images

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/images/Images.hx`](../src/helix/services/images/Images.hx), `import helix.services.images.Images;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.IDecodedImage;`](../../platform/api/IDecodedImage.md), [`import helix.platform.IImageDecoder;`](../../platform/api/IImageDecoder.md).


Provides images by path: each file located through the assets, decoded off the main thread where the platform can, into pixels.

Images doesn't draw anything or store anything on the GPU: what an application draws with is its own (`IGraphics.createTexture` accepts an image's pixels as they are). The application polls it once a frame, as it does the decoder.

```haxe
var images = new Images(decoder, assets);
images.load("player.png", image -> texture = graphics.createTexture(image.width, image.height, [image.pixels]));
```

```haxe
function new(decoder:IImageDecoder, assets:Assets)
function load(path:String, loaded:ImageData -> Void, ?failed:String -> Void):() -> Void
function loadAsEncoded(path:String, loaded:EncodedImageData -> Void, ?failed:String -> Void):() -> Void
function decode(encoded:haxe.io.Bytes, decoded:ImageData -> Void, ?failed:String -> Void):() -> Void
function decodeForGpu(encoded:haxe.io.Bytes, decoded:IDecodedImage -> Void, ?failed:String -> Void):() -> Void
function poll():Void
function dispose():Void
```

- `new`: Creates the images over the platform's decoder, locating files through the assets.
  - `decoder`: The platform's image decoder.
  - `assets`: Where files are located.
- `load`: Loads an image file and decodes it: PNG, JPEG, BMP, TGA, or a GIF's first frame.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the image.
  - `failed`: Optional. Receives why it couldn't be loaded or decoded. When omitted, the failure is logged.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  One of `loaded` or `failed` is called once, at a later `poll`, never during this call.
- `loadAsEncoded`: Loads an image file as it is encoded, decoded for the GPU beside it, for an image that is drawn and whose pixels aren't read or changed: `load` returns an image's pixels, which stay in memory.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the image, which the receiver disposes.
  - `failed`: Optional. Receives why it couldn't be loaded or decoded, the file named. When omitted, the failure is logged.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  One of `loaded` or `failed` is called once, at a later `poll`, never during this call.
- `decode`: Decodes an image contained in other bytes, such as a model's.
  - `encoded`: The image file's bytes.
  - `decoded`: Receives the image, its `path` "".
  - `failed`: Optional. Receives why it couldn't be decoded. When omitted, the failure is logged.
  - returns: A function that aborts the decode; the callbacks aren't called after it, and once one was, it doesn't do anything.

  One of `decoded` or `failed` is called once, at a later `poll`, never during this call.
- `decodeForGpu`: Decodes an image file for the GPU (`IImageDecoder.decodeForGpu`): in a page the browser's decoded image, uploaded as it is by `IGraphics.createTextureFromImage`, so the application never stores its pixels; natively the pixels.
  - `encoded`: The image file's bytes.
  - `decoded`: Receives the image, which the receiver disposes once uploaded.
  - `failed`: Optional. Receives why it couldn't be decoded. When omitted, the failure is logged.
  - returns: A function that aborts the decode; the callbacks aren't called after it, and once one was, it doesn't do anything. An image decoded after the abort is disposed.

  One of `decoded` or `failed` is called once, at a later `poll`, never during this call.
- `poll`: Delivers what was loaded and decoded since the last poll.
- `dispose`: Aborts every load and decode in flight. The images aren't used after it.
