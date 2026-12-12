# GltfImage

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfImage.hx`](../src/helix/formats/gltf/GltfImage.hx), `import helix.formats.gltf.GltfImage;`

Represents one image of a glTF model: its encoded file's bytes when the model contains them, or the path of its own file.

An image contained in the model (a buffer view, a base64 `data:` URI) has `encoded` but not `path`; one in a file of its own has `path`, URI-decoded and resolved against the model's directory, but not `encoded`. The image isn't decoded: `encoded` is the PNG or JPEG file.

```haxe
final encoded:Null<haxe.io.Bytes>
final path:Null<String>
final mimeType:Null<String>
```

- `encoded`: Gets the image's encoded file, or null when it is in a file of its own (`path`).
- `path`: Gets the path of the image's own file, resolved against the model's directory, or null when the model contains it (`encoded`).
- `mimeType`: Gets the image's media type as the file writes it (`image/png`, `image/jpeg`), or null when the file doesn't have one.
