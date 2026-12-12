# StbImageDecoderAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/imagedecoder/stb/StbImageDecoderAdapter.hx`](../src/helix/platform/adapters/imagedecoder/stb/StbImageDecoderAdapter.hx), `import helix.platform.adapters.imagedecoder.stb.StbImageDecoderAdapter;`, implements `IImageDecoder`

Provides `IImageDecoder` natively over stb_image, each decode on a worker thread.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, decoded:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function decodeForGpu(encoded:haxe.io.Bytes, decoded:IDecodedImage -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder.
- `dispose`: Closes the decoder: a decode still running on its worker finishes, and its result is discarded.
