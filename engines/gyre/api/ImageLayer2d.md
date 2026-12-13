# ImageLayer2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ImageLayer2d.hx`](../src/helix/gyre/ImageLayer2d.hx), `import helix.gyre.ImageLayer2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.formats.tiled.TiledLayer;`](../../../libs/formats/api/TiledLayer.md), [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents an image layer of a `TileMap2d`: one image, its top left corner at the node's origin, at its size in pixels, repeated across the view when the layer repeats it (`repeatX`, `repeatY`).

The image is the map's data's, decoded with it, and isn't drawn while it is missing. An image that failed to load is drawn magenta.

```haxe
final tiledLayer:TiledLayer
final imageHandle:ResourceHandle<ImageData>
var tint:Int
final parallaxX:Float
final parallaxY:Float
```

- `tiledLayer`: Gets the layer as the map's data has it.
- `imageHandle`: Gets the layer's image, decoded with the map's data: `ResourceHandle.none` for a layer without an image, or an image that failed to load. The map's data retains it.
- `tint`: Gets or sets the color the image is multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'.
- `parallaxX`: Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'.
- `parallaxY`: Gets how far the layer moves on y for a move of the camera.
