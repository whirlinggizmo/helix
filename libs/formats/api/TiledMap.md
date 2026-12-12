# TiledMap

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/tiled/TiledMap.hx`](../src/helix/formats/tiled/TiledMap.hx), `import helix.formats.tiled.TiledMap;`

Represents a map created in Tiled, read from its JSON (`.tmj`): its grid, its layers, its tilesets and its properties, as plain data.

`read` accepts the map's text and its path. A tileset embedded in the map is read then; one in a `.tsj` file of its own is listed in `missingTilesets`, its path resolved against the map's, for the caller to read and pass to `setTileset`. `tilesets` throws while one is missing. A tileset saved as Tiled's XML (`.tsx`) isn't read, and a map saved as XML (`.tmx`) isn't either.

Every orientation is read: orthogonal, isometric, staggered and hexagonal, with their stagger and hexagon fields. A tile layer's data is read as an array of global ids, or base64 uncompressed, zlib or gzip; data compressed with Zstandard throws. An infinite map's chunks are read into one grid for each layer, its first column and row where its chunks start (`TiledLayer.firstColumn`).

A cell's global id names a tileset's tile (`findTileset`, `findTile`) in its low bits (`ID_MASK`), and the tile's flips in its high bits: `FLIPPED_HORIZONTALLY`, `FLIPPED_VERTICALLY` and `FLIPPED_DIAGONALLY`, and in a hexagonal map `ROTATED_HEXAGONAL_120`. A tile is flipped across its diagonal from its top left corner first, then horizontally, then vertically.

```haxe
var map = TiledMap.read(text, "maps/level1.tmj");
for (missing in map.missingTilesets)
	map.setTileset(missing.tilesetIndex, fetched(missing.path));
var ground = map.findLayer("ground");
var tile = map.findTile(ground.getCell(3, 4));
```

```haxe
static inline var ID_MASK:Int
static inline var FLIPPED_HORIZONTALLY:Int
static inline var FLIPPED_VERTICALLY:Int
static inline var FLIPPED_DIAGONALLY:Int
static inline var ROTATED_HEXAGONAL_120:Int
static function read(text:String, path:String):TiledMap
final path:String
final orientation:String
final renderOrder:String
final infinite:Bool
final columnCount:Int
final rowCount:Int
final tileWidth:Int
final tileHeight:Int
final hexSideLength:Int
final staggerAxis:String
final staggerIndex:String
final parallaxOriginX:Float
final parallaxOriginY:Float
final backgroundColor:Int
final className:String
final properties:TiledProperties
final layers:haxe.ds.ReadOnlyArray<TiledLayer>
var tilesets(get, never):haxe.ds.ReadOnlyArray<TiledTileset>
var missingTilesets(get, never):Array<{tilesetIndex:Int, path:String}>
function setTileset(tilesetIndex:Int, text:String):Void
function findTileset(globalId:Int):Int
function findTile(globalId:Int):Null<TiledTile>
function findLayer(name:String):Null<TiledLayer>
```

- `ID_MASK`: The bits of a global id that are its tile's id plus its tileset's `firstGlobalId`: the others are its flips.
- `FLIPPED_HORIZONTALLY`: The bit of a global id that flips its tile horizontally, left for right.
- `FLIPPED_VERTICALLY`: The bit of a global id that flips its tile vertically, top for bottom.
- `FLIPPED_DIAGONALLY`: The bit of a global id that flips its tile across its diagonal from its top left corner to its bottom right, in an orthogonal or isometric map; in a hexagonal map, that turns it by 60 degrees.
- `ROTATED_HEXAGONAL_120`: The bit of a global id that turns its tile by 120 degrees, in a hexagonal map.
- `read`: Reads a map's JSON (`.tmj`).
  - `text`: The file's text.
  - `path`: The file's path, against whose directory the paths of its tilesets and images are resolved.
  - returns: The map.
  - throws `String`: The text isn't JSON or isn't a map Tiled writes, a layer's data can't be read, or a tileset is Tiled's XML (`.tsx`), which the message names.

  Tilesets embedded in the map are read now; those in files of their own are listed in `missingTilesets`.
- `path`: Gets the map's path, as `read` accepted it.
- `orientation`: Gets the map's orientation, as Tiled writes it: `orthogonal`, `isometric`, `staggered` or `hexagonal`.
- `renderOrder`: Gets the order Tiled draws the map's tiles in, as Tiled writes it: `right-down`, `right-up`, `left-down` or `left-up`.
- `infinite`: Gets a value indicating whether the map is infinite: its tile layers' cells are read from their chunks.
- `columnCount`: Gets the count of the map's columns, as the file writes it.
- `rowCount`: Gets the count of the map's rows, as the file writes it.
- `tileWidth`: Gets a cell's width, in pixels.
- `tileHeight`: Gets a cell's height, in pixels.
- `hexSideLength`: Gets the length of a hexagon's side, in pixels, in a hexagonal map: 0 otherwise.
- `staggerAxis`: Gets the axis a staggered or hexagonal map staggers, as Tiled writes it: `x` or `y`.
- `staggerIndex`: Gets which rows or columns a staggered or hexagonal map shifts, as Tiled writes it: `odd` or `even`.
- `parallaxOriginX`: Gets the place in the map at which a layer's parallax doesn't move it, in pixels to the right.
- `parallaxOriginY`: Gets the place in the map at which a layer's parallax doesn't move it, in pixels downward.
- `backgroundColor`: Gets the map's background color, 0xAARRGGBB: 0 when it doesn't have one.
- `className`: Gets the map's class: empty when it doesn't have one.
- `properties`: Gets the map's custom properties.
- `layers`: Gets the map's layers, in their order: the first is drawn under the others.
- `tilesets`: Gets the map's tilesets, in the file's order, those in files of their own read by `setTileset`.
  - throws `String`: A tileset in a file of its own is still missing (`missingTilesets`), which the message names.
- `missingTilesets`: Gets the tilesets in `.tsj` files of their own that are still missing, each its index in `tilesets` (`tilesetIndex`) and its file's path, resolved against the map's directory. Empty once every tileset is read.
- `setTileset`: Sets a tileset in a file of its own to that file's text, read as `TiledTileset.read` reads it.
  - `tilesetIndex`: The tileset's index, as `missingTilesets` lists it.
  - `text`: The `.tsj` file's text.
  - throws `String`: The index is out of range or names an embedded tileset, or the text isn't a tileset, which the message names.
- `findTileset`: Returns the index of the tileset a global id's tile is in. The flip bits are ignored.
  - `globalId`: The global id, as a cell or a tile object has it.
  - returns: The tileset's index in `tilesets`, or -1 for 0, an id outside every tileset, or a tileset still missing.
- `findTile`: Returns the tile a global id names, as its tileset lists it. The flip bits are ignored.
  - `globalId`: The global id, as a cell or a tile object has it.
  - returns: The tile, or null when its tileset doesn't list it (it doesn't have a class, properties, an animation, collision shapes or an image of its own), or for 0 or an id outside every tileset.
- `findLayer`: Returns the first layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name.
  - returns: The layer, or null when there isn't one.
