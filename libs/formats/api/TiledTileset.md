# TiledTileset

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/tiled/TiledTileset.hx`](../src/helix/formats/tiled/TiledTileset.hx), `import helix.formats.tiled.TiledTileset;`

Represents a Tiled tileset as a map uses it: an image cut into a grid of tiles, or a collection of images, a tile each, and the tiles it lists with their classes, properties, animations and collision shapes (`tiles`).

A map's cells name a tile by its global id: the tileset's `firstGlobalId` plus the tile's id. A tileset's image is cut from its top left corner, `margin` pixels in, each tile `tileWidth` by `tileHeight` with `spacing` pixels between them, `columnCount` tiles a row (`getTileX` and `getTileY`). A collection of images has a tile for each image, listed in `tiles`, and `imagePath` is empty.

A tileset is embedded in its map, or a `.tsj` file of its own that `read` reads (`TiledMap.missingTilesets`).

```haxe
static function read(text:String, path:String, firstGlobalId:Int):TiledTileset
final name:String
final className:String
final path:String
final firstGlobalId:Int
final tileWidth:Int
final tileHeight:Int
final tileCount:Int
final columnCount:Int
final margin:Int
final spacing:Int
final imagePath:String
final imageWidth:Int
final imageHeight:Int
final transparentColor:Int
final tileOffsetX:Int
final tileOffsetY:Int
final objectAlignment:String
final tileRenderSize:String
final fillMode:String
final properties:TiledProperties
final tiles:haxe.ds.ReadOnlyArray<TiledTile>
function hasGlobalId(globalId:Int):Bool
function findTile(tileId:Int):Null<TiledTile>
function getTileX(tileId:Int):Int
function getTileY(tileId:Int):Int
```

- `read`: Reads a tileset's own `.tsj` file.
  - `text`: The file's text.
  - `path`: The file's path, against whose directory the paths of its images are resolved.
  - `firstGlobalId`: The global id of its first tile in the map that names it (its `firstgid` there).
  - returns: The tileset.
  - throws `String`: The text isn't JSON, or isn't a tileset Tiled writes, which the message names.
- `name`: Gets the tileset's name.
- `className`: Gets the tileset's class: empty when it doesn't have one.
- `path`: Gets the path of the tileset's own `.tsj` file: empty for a tileset embedded in its map.
- `firstGlobalId`: Gets the global id of the tileset's first tile in the map: a tile's global id is this plus the tile's id.
- `tileWidth`: Gets a tile's width in the tileset's image, in pixels; for a collection of images, the widest image's.
- `tileHeight`: Gets a tile's height in the tileset's image, in pixels; for a collection of images, the tallest image's.
- `tileCount`: Gets the count of the tileset's tiles.
- `columnCount`: Gets the count of tiles a row of the tileset's image contains: 0 for a collection of images.
- `margin`: Gets the pixels around the image's edge before the first tile.
- `spacing`: Gets the pixels between two tiles of the image.
- `imagePath`: Gets the path of the tileset's image, resolved against the directory of the file the tileset is in: empty for a collection of images.
- `imageWidth`: Gets the width of the tileset's image, in pixels: 0 for a collection of images.
- `imageHeight`: Gets the height of the tileset's image, in pixels: 0 for a collection of images.
- `transparentColor`: Gets the color of the image drawn transparent, 0xAARRGGBB: 0 when the tileset doesn't name one.
- `tileOffsetX`: Gets the tiles' offset from their cell when drawn, in pixels to the right (Tiled's drawing offset).
- `tileOffsetY`: Gets the tiles' offset from their cell when drawn, in pixels downward.
- `objectAlignment`: Gets how a tile object is placed at its `x` and `y`, as Tiled writes it: `unspecified` (the bottom left corner in an orthogonal map, the bottom middle in an isometric one), `topleft`, `top`, `topright`, `left`, `center`, `right`, `bottomleft`, `bottom` or `bottomright`.
- `tileRenderSize`: Gets the size a tile is drawn at in a map, as Tiled writes it: `tile` (its own size) or `grid` (the map's cell size).
- `fillMode`: Gets how a tile drawn at the map's cell size fills the cell, as Tiled writes it: `stretch` or `preserve-aspect-fit`.
- `properties`: Gets the tileset's custom properties.
- `tiles`: Gets the tiles the tileset lists, in the file's order: each with a class, properties, an animation, collision shapes or an image of its own.
- `hasGlobalId`: Returns whether a global id is one of the tileset's tiles. The flip bits are ignored.
  - `globalId`: The global id, as a cell or a tile object has it.
  - returns: True when the id is one of the tileset's tiles.
- `findTile`: Returns a tile the tileset lists.
  - `tileId`: The tile's id in the tileset.
  - returns: The tile, or null when the tileset doesn't list it.
- `getTileX`: Returns the left edge of a tile in the tileset's image.
  - `tileId`: The tile's id in the tileset.
  - returns: The edge, in pixels: 0 for a collection of images.
- `getTileY`: Returns the top edge of a tile in the tileset's image.
  - `tileId`: The tile's id in the tileset.
  - returns: The edge, in pixels: 0 for a collection of images.
