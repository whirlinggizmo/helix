# TiledLayer

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/tiled/TiledLayer.hx`](../src/helix/formats/tiled/TiledLayer.hx), `import helix.formats.tiled.TiledLayer;`

Represents a layer of a Tiled map: its kind and what it contains, its name, visibility, opacity, offset, parallax, tint and properties.

A map's layers are drawn in their order, the first under the others, and a group's layers in its place, its offset, opacity, visibility, tint and parallax applied to them as well as their own. Each kind's own fields are empty or 0 for the other kinds: a tile layer has `cells`, an object layer `objects`, an image layer `imagePath`, and a group `layers`.

```haxe
final kind:TiledLayerKind
final id:Int
final name:String
final className:String
final visible:Bool
final opacity:Float
final offsetX:Float
final offsetY:Float
final parallaxX:Float
final parallaxY:Float
final tint:Int
final properties:TiledProperties
final firstColumn:Int
final firstRow:Int
final columnCount:Int
final rowCount:Int
final cells:haxe.ds.ReadOnlyArray<Int>
final objects:haxe.ds.ReadOnlyArray<TiledObject>
final drawOrder:String
final imagePath:String
final imageWidth:Int
final imageHeight:Int
final repeatX:Bool
final repeatY:Bool
final transparentColor:Int
final layers:haxe.ds.ReadOnlyArray<TiledLayer>
function getCell(column:Int, row:Int):Int
```

- `kind`: Gets what the layer contains.
- `id`: Gets the layer's id, unique in its map; 0 when the file doesn't write one.
- `name`: Gets the layer's name.
- `className`: Gets the layer's class: empty when it doesn't have one.
- `visible`: Gets a value indicating whether the layer is shown.
- `opacity`: Gets the layer's opacity, from 0 to 1.
- `offsetX`: Gets the layer's offset from its group's place, in pixels to the right.
- `offsetY`: Gets the layer's offset from its group's place, in pixels downward.
- `parallaxX`: Gets how far the layer moves on x for a move of the view, multiplied by its group's: 1 moves with the map, 0.5 at half the speed, 0 stays in place.
- `parallaxY`: Gets how far the layer moves on y for a move of the view, multiplied by its group's.
- `tint`: Gets the color the layer's tiles and images are multiplied by, 0xAARRGGBB: opaque white by default.
- `properties`: Gets the layer's custom properties.
- `firstColumn`: Gets a tile layer's first column: negative or past 0 for an infinite map's layer, whose cells are its chunks' union; 0 otherwise.
- `firstRow`: Gets a tile layer's first row.
- `columnCount`: Gets the count of a tile layer's columns.
- `rowCount`: Gets the count of a tile layer's rows.
- `cells`: Gets a tile layer's cells, row by row from the top, each its global tile id with its flip bits (`TiledMap.ID_MASK`); 0 for an empty cell. The cell at a column and row is at `(row - firstRow) * columnCount + column - firstColumn`.
- `objects`: Gets an object layer's objects, in the file's order.
- `drawOrder`: Gets the order an object layer's objects are drawn in, as Tiled writes it: `topdown` (by their y) or `index` (in their order).
- `imagePath`: Gets the path of an image layer's image, resolved against the map's directory: empty for another kind, or an image layer without an image.
- `imageWidth`: Gets the width of an image layer's image, in pixels, as the file writes it: 0 when it doesn't.
- `imageHeight`: Gets the height of an image layer's image, in pixels, as the file writes it: 0 when it doesn't.
- `repeatX`: Gets a value indicating whether an image layer's image is repeated across the map.
- `repeatY`: Gets a value indicating whether an image layer's image is repeated down the map.
- `transparentColor`: Gets the color of an image layer's image drawn transparent, 0xAARRGGBB: 0 when the layer doesn't name one.
- `layers`: Gets a group's layers, in their order.
- `getCell`: Returns a tile layer's cell: its global tile id, its flip bits included.
  - `column`: The cell's column.
  - `row`: The cell's row.
  - returns: The global id, or 0 for an empty cell, a place outside the layer, or a layer of another kind.
