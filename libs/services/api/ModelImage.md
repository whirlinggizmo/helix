# ModelImage

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/models/ModelImage.hx`](../src/helix/services/models/ModelImage.hx), `import helix.services.models.ModelImage;`
Types of other libraries it names: [`import helix.platform.IDecodedImage;`](../../platform/api/IDecodedImage.md).


Represents one of a model's images: its file's bytes, and the image decoded for the GPU from them.

`Models` decodes each image through `Images.decodeForGpu`, so an application draws it without storing its pixels. What uploads it receives the decoded image once (`takeDecoded`) and disposes it once sent. `encoded` stays with the model, so the image can be decoded again (`Images.decodeForGpu`), as a texture lost with the GPU's context is.

```haxe
final path:String
final encoded:haxe.io.Bytes
final width:Int
final height:Int
function takeDecoded():Null<IDecodedImage>
function dispose():Void
```

- `path`: Gets the path of the image's own file, as the assets name it, or "" for an image contained in the model's file.
- `encoded`: Gets the image file's bytes: the file at `path`, or the model's bytes containing the image (a glTF buffer view, or a `data:` URI decoded). `Images.decodeForGpu` decodes them again.
- `width`: Gets its width, in pixels.
- `height`: Gets its height, in pixels.
- `takeDecoded`: Returns the image decoded for the GPU, once: the caller owns it, uploads it (`IGraphics.createTextureFromImage`) or reads its pixels, and disposes it after.
  - returns: The decoded image, or null once it was returned or disposed.
- `dispose`: Frees the decoded image while it is retained. `encoded` stays.
