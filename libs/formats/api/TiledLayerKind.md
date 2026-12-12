# TiledLayerKind

[Back to the library](README.md)

*enum* in [`libs/formats/src/helix/formats/tiled/TiledLayerKind.hx`](../src/helix/formats/tiled/TiledLayerKind.hx), `import helix.formats.tiled.TiledLayerKind;`

Specifies what a Tiled layer contains.

- `Tiles`: A grid of cells, each a global tile id (`TiledLayer.cells`): Tiled's `tilelayer`.
- `Objects`: Objects placed freely (`TiledLayer.objects`): Tiled's `objectgroup`.
- `Image`: One image (`TiledLayer.imagePath`): Tiled's `imagelayer`.
- `Group`: Other layers (`TiledLayer.layers`): Tiled's `group`.
