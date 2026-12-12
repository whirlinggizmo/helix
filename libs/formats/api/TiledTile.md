# TiledTile

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/tiled/TiledTile.hx`](../src/helix/formats/tiled/TiledTile.hx), `import helix.formats.tiled.TiledTile;`

Represents a tile a Tiled tileset lists: one with a class, custom properties, an animation, collision shapes or an image of its own.

A tileset lists only those tiles (`TiledTileset.tiles`); a tile of a tileset's image without any of them isn't listed. A tile of a tileset of separate images (a collection of images) is always listed, with its image.

```haxe
final id:Int
final className:String
final probability:Float
final properties:TiledProperties
final frames:haxe.ds.ReadOnlyArray<TiledFrame>
final objects:haxe.ds.ReadOnlyArray<TiledObject>
final imagePath:String
final imageWidth:Int
final imageHeight:Int
final x:Int
final y:Int
final width:Int
final height:Int
```

- `id`: Gets the tile's id in its tileset: its global id less the tileset's `firstGlobalId`.
- `className`: Gets the tile's class (Tiled's `class`, or its `type` before Tiled 1.9): empty when it doesn't have one.
- `probability`: Gets the tile's probability of being chosen by Tiled's terrain and random brushes, 1 by default.
- `properties`: Gets the tile's custom properties.
- `frames`: Gets the tile's animation, its frames in order: empty when it isn't animated.
- `objects`: Gets the tile's collision shapes, in the tile's pixels from its top left corner: empty when it doesn't have any.
- `imagePath`: Gets the path of the tile's own image, resolved against the tileset's directory: empty for a tile of the tileset's image.
- `imageWidth`: Gets the width of the tile's own image, in pixels: 0 for a tile of the tileset's image.
- `imageHeight`: Gets the height of the tile's own image, in pixels: 0 for a tile of the tileset's image.
- `x`: Gets the left edge of the tile's rectangle in its image, in pixels: its place in the tileset's image, or in its own image.
- `y`: Gets the top edge of the tile's rectangle in its image, in pixels.
- `width`: Gets the width of the tile's rectangle in its image, in pixels.
- `height`: Gets the height of the tile's rectangle in its image, in pixels.
