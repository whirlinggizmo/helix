# ImageFilter

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/images/ImageFilter.hx`](../src/helix/services/images/ImageFilter.hx), `import helix.services.images.ImageFilter;`

Specifies how `ImageData.resize` produces the pixels between the source's pixels.

- `ImageFilter.Nearest`: Samples the nearest pixel: hard edges, for pixel art.
- `ImageFilter.Bilinear`: Blends the nearest four pixels, weighted by distance and by alpha.
- `ImageFilter.Bicubic`: Blends the nearest sixteen pixels on a Catmull-Rom curve, weighted by alpha: sharper than `Bilinear`, for photographs.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Nearest, Bilinear): what Std.string, interpolation and trace show.
