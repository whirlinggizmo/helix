# TileLayer2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/TileLayer2d.hx`](../src/helix/gyre/TileLayer2d.hx), `import helix.gyre.TileLayer2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.formats.tiled.TiledLayer;`](../../../libs/formats/api/TiledLayer.md), [`import helix.formats.tiled.TiledTile;`](../../../libs/formats/api/TiledTile.md), [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents a tile layer of a `TileMap2d`: a grid of cells, each a global tile id with its flip bits, drawn from the map's tilesets.

A cell is `TileMap2d.tileWidth` by `tileHeight` of the node's local units, the map's pixels, from the map's top left corner; an infinite map's layer starts at `firstColumn` and `firstRow`, which may be negative. A tile is drawn from its cell's bottom left corner at its own size, moved by its tileset's offset, flipped as its id's bits state (`TiledMap.FLIPPED_HORIZONTALLY`, `FLIPPED_VERTICALLY`, `FLIPPED_DIAGONALLY`), its pixels sampled nearest. An animated tile displays its frames on the scene's clock, the real one under `Always`, every cell of it in step. A tile whose image failed to load is drawn magenta.

The layer's cells are its own copy of the map's: `setCell` changes this layer alone, and is drawn at the next frame. Only the cells in the camera's view are written each frame, so a large map costs the cells its view displays. The tiles of one image in a layer are one draw, unless the map's tiles reach out of their cells, when they are drawn in the map's render order and a draw ends where the image changes.

```haxe
final tiledLayer:TiledLayer
var tint:Int
final parallaxX:Float
final parallaxY:Float
final firstColumn:Int
final firstRow:Int
final columnCount:Int
final rowCount:Int
var solid(default, set):Bool
function getCell(column:Int, row:Int):Int
function setCell(column:Int, row:Int, globalId:Int):Bool
function getTile(column:Int, row:Int):Null<TiledTile>
function getColumnAt(x:Float):Int
function getRowAt(y:Float):Int
function computeCellCenter(column:Int, row:Int, ?out:Vector2):Vector2
```

- `tiledLayer`: Gets the layer as the map's data has it.
- `tint`: Gets or sets the color the layer's tiles are multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'.
- `parallaxX`: Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'. 1 moves with the map, 0 stays in place in the view. The layer is moved by the camera's distance from the map's parallax origin (`TiledMap.parallaxOriginX`) times 1 less this.
- `parallaxY`: Gets how far the layer moves on y for a move of the camera.
- `firstColumn`: Gets the layer's first column: negative or past 0 in an infinite map.
- `firstRow`: Gets the layer's first row.
- `columnCount`: Gets the count of the layer's columns.
- `rowCount`: Gets the count of the layer's rows.
- `solid`: Gets or sets a value indicating whether the layer's tiles stop bodies (`Body2d`). False by default.
  A tile is solid where the rectangles of its collision shapes are, drawn in Tiled's collision editor, and follow its flips. A tile without one is solid in its whole cell. The collision shapes that aren't rectangles are ignored, logged once for a map. A cell set by `setCell` changes at the next step.

  The tiles are those of an orthogonal map. They are solid where the layer's node is: its place, turn and scale apply, and its parallax doesn't, so a solid layer's is 1. They stay solid while the layer isn't visible. A tile meets the bodies whose `Collider2d.mask` includes group 1.

  A layer that the application moves, itself or with its map or a node above, moves the bodies standing on its tiles and pushes the bodies it moves into, as a moved `Collider2d` does. A body stops moving with it once `setCell` empties the cell it stands on. To place the layer elsewhere at once, set `solid` to false for a step.

  A map loaded again has the same layers solid. Its layers are other nodes, created at the map's place: the bodies on the old layers aren't moved by the change.
- `getCell`: Returns a cell's global tile id, its flip bits included (`TiledMap.ID_MASK`).
  - `column`: The cell's column, from `firstColumn`.
  - `row`: The cell's row, from `firstRow`.
  - returns: The global id, or 0 for an empty cell or a place outside the layer.
- `setCell`: Sets a cell's global tile id, its flip bits included, drawn at the next frame. 0 empties the cell.
  - `column`: The cell's column, from `firstColumn`.
  - `row`: The cell's row, from `firstRow`.
  - `globalId`: The global id: a tileset's `firstGlobalId` plus the tile's id, and the flip bits (`TiledMap.FLIPPED_HORIZONTALLY`).
  - returns: False when the place is outside the layer or the id isn't a tile of the map's tilesets.
- `getTile`: Returns a cell's tile as its tileset lists it, with its class, properties, animation and collision shapes.
  - `column`: The cell's column, from `firstColumn`.
  - `row`: The cell's row, from `firstRow`.
  - returns: The tile, or null for an empty cell, a place outside the layer, or a tile its tileset doesn't list.
- `getColumnAt`: Returns the column containing a place in the node's local units, the map's pixels. A place outside the layer returns a column outside it.
  - `x`: The place's x, in the node's local units.
  - returns: The column.
- `getRowAt`: Returns the row containing a place in the node's local units, the map's pixels. A place outside the layer returns a row outside it.
  - `y`: The place's y, in the node's local units, growing downward.
  - returns: The row.
- `computeCellCenter`: Computes the middle of a cell in the node's local units, the map's pixels.
  - `column`: The cell's column.
  - `row`: The cell's row.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The cell's middle.
