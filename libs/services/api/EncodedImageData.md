# EncodedImageData

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/images/EncodedImageData.hx`](../src/helix/services/images/EncodedImageData.hx), `import helix.services.images.EncodedImageData;`
Types of other libraries it names: [`import helix.platform.IDecodedImage;`](../../platform/api/IDecodedImage.md).


Represents an image as its file has it, encoded, and ready to be uploaded to the GPU: for an image that is drawn, whose pixels an application doesn't read or change. `ImageData` is an image's pixels.

`Images.loadAsEncoded` loads one, and a model's images are these (`ModelData.images`). It has the image decoded for the GPU too, which what uploads it receives once (`takeDecoded`) and disposes once sent, so an application never stores its pixels. `encoded` stays, for `Images.decodeForGpu` to decode it again, as a texture lost with the GPU's context is, for `Images.decode` to return its pixels, or to write to a file.

```haxe
final path:String
final encoded:haxe.io.Bytes
final width:Int
final height:Int
function takeDecoded():Null<IDecodedImage>
function dispose():Void
```

- `path`: Gets the path of the image's own file, as the assets name it, or "" for an image contained in another file, such as a model's.
- `encoded`: Gets the image file's bytes: the file at `path`, or the bytes that contain the image (a model's glTF buffer view, or a `data:` URI decoded). `Images.decodeForGpu` decodes them again.
- `width`: Gets its width, in pixels.
- `height`: Gets its height, in pixels.
- `takeDecoded`: Returns the image decoded for the GPU, once: the caller owns it, uploads it (`IGraphics.createTextureFromImage`) or reads its pixels, and disposes it after.
  - returns: The decoded image, or null once it was returned or disposed.
- `dispose`: Frees the decoded image while it is retained. `encoded` stays.
