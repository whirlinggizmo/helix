# helix.formats.tiled

[Back to the library](README.md)

## TiledFrame

*class* in [`libs/formats/src/helix/formats/tiled/TiledFrame.hx`](../src/helix/formats/tiled/TiledFrame.hx), `import helix.formats.tiled.TiledFrame;`

Represents one frame of an animated tile: the tile shown and for how long.

```haxe
final tileId:Int
final duration:Float
```

- `tileId`: Gets the id of the tile shown, in the animated tile's tileset.
- `duration`: Gets how long the tile is shown, in seconds.

## TiledLayer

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

## TiledLayerKind

*enum* in [`libs/formats/src/helix/formats/tiled/TiledLayerKind.hx`](../src/helix/formats/tiled/TiledLayerKind.hx), `import helix.formats.tiled.TiledLayerKind;`

Specifies what a Tiled layer contains.

- `Tiles`: A grid of cells, each a global tile id (`TiledLayer.cells`): Tiled's `tilelayer`.
- `Objects`: Objects placed freely (`TiledLayer.objects`): Tiled's `objectgroup`.
- `Image`: One image (`TiledLayer.imagePath`): Tiled's `imagelayer`.
- `Group`: Other layers (`TiledLayer.layers`): Tiled's `group`.

## TiledMap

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

## TiledObject

*class* in [`libs/formats/src/helix/formats/tiled/TiledObject.hx`](../src/helix/formats/tiled/TiledObject.hx), `import helix.formats.tiled.TiledObject;`

Represents an object of a Tiled object layer, or of a tile's collision shapes: its shape, place, size, rotation and properties, in the map's pixels.

What an object stands for is the application's own: a spawn point, a trigger area, a path, a tile placed freely, read from its name, `className` and `properties`. `x` and `y` are in the pixels of the layer's or the tile's own units, without the layer's offset, and the shape is turned by `rotation` about them.

```haxe
final id:Int
final name:String
final className:String
final kind:TiledObjectKind
final x:Float
final y:Float
final width:Float
final height:Float
final rotation:Float
final visible:Bool
final globalId:Int
final points:haxe.ds.ReadOnlyArray<Float>
final templatePath:String
final properties:TiledProperties
final text:String
final fontFamily:String
final pixelSize:Int
final wrap:Bool
final color:Int
final bold:Bool
final italic:Bool
final underline:Bool
final strikeOut:Bool
final kerning:Bool
final horizontalAlignment:String
final verticalAlignment:String
```

- `id`: Gets the object's id, unique in its map; 0 when the file doesn't write one.
- `name`: Gets the object's name: empty when it doesn't have one.
- `className`: Gets the object's class (Tiled's `class`, or its `type` before Tiled 1.9): empty when it doesn't have one.
- `kind`: Gets the object's shape.
- `x`: Gets the object's x, in pixels: a point's, a polygon's origin, or a rectangle's left edge.
- `y`: Gets the object's y, in pixels, growing downward: a point's, a polygon's origin, or a rectangle's top edge (a tile's bottom edge in an orthogonal map).
- `width`: Gets the object's width, in pixels: 0 for a point, a polygon and a polyline.
- `height`: Gets the object's height, in pixels: 0 for a point, a polygon and a polyline.
- `rotation`: Gets the object's rotation about `x` and `y`, in radians, clockwise on the screen.
- `visible`: Gets a value indicating whether the object is shown.
- `globalId`: Gets a tile object's global tile id, its flip bits included (`TiledMap.ID_MASK`); 0 for another shape.
- `points`: Gets a polygon's or a polyline's points relative to `x` and `y`, x and y for each, in pixels; empty for another shape.
- `templatePath`: Gets the path of the template the object is an instance of (a `.tj` or `.tx` file), resolved against the directory of the file the object is in; empty when it isn't one.
  _Note that a template's fields aren't merged into the object: the object's fields are those its own file writes._
- `properties`: Gets the object's custom properties.
- `text`: Gets a text object's text: empty for another shape.
- `fontFamily`: Gets a text object's font family; "sans-serif" by default.
- `pixelSize`: Gets a text object's font size, in pixels; 16 by default.
- `wrap`: Gets a value indicating whether a text object's lines wrap at its width.
- `color`: Gets a text object's color, 0xAARRGGBB; opaque black by default.
- `bold`: Gets a value indicating whether a text object's font is bold.
- `italic`: Gets a value indicating whether a text object's font is italic.
- `underline`: Gets a value indicating whether a text object is underlined.
- `strikeOut`: Gets a value indicating whether a text object is struck out.
- `kerning`: Gets a value indicating whether a text object's glyphs are kerned; true by default.
- `horizontalAlignment`: Gets a text object's alignment across its width, as Tiled writes it: `left`, `center`, `right` or `justify`.
- `verticalAlignment`: Gets a text object's alignment down its height, as Tiled writes it: `top`, `center` or `bottom`.

## TiledObjectKind

*enum* in [`libs/formats/src/helix/formats/tiled/TiledObjectKind.hx`](../src/helix/formats/tiled/TiledObjectKind.hx), `import helix.formats.tiled.TiledObjectKind;`

Specifies the shape of a Tiled object, as Tiled's tools place it.

- `Rectangle`: A rectangle, `x` and `y` its top left corner before its rotation.
- `Ellipse`: An ellipse within the rectangle at `x` and `y` of `width` by `height`.
- `Point`: A point at `x` and `y`, without a size.
- `Polygon`: A closed polygon through `points`, relative to `x` and `y`.
- `Polyline`: An open line through `points`, relative to `x` and `y`.
- `Text`: A text in the rectangle at `x` and `y` of `width` by `height` (`TiledObject.text`).
- `Tile`: A tile (`TiledObject.globalId`) drawn in the rectangle of `width` by `height`, placed by its tileset's object alignment: in an orthogonal map, `x` and `y` are its bottom left corner.

## TiledProperties

*class* in [`libs/formats/src/helix/formats/tiled/TiledProperties.hx`](../src/helix/formats/tiled/TiledProperties.hx), `import helix.formats.tiled.TiledProperties;`

Represents the custom properties of a Tiled map, tileset, tile, layer or object: each a name, Tiled's type and a value, read by name.

The types are Tiled's: `string`, `int`, `float`, `bool`, `color`, `file`, `object` (another object's id) and `class` (members of their own, `getMembers`). An enum property is a `string` or an `int` whose `getPropertyType` is the enum's name. A `file`'s path is resolved against the directory of the file the property is in. A class's members are typed by their JSON values, as the map file doesn't state their types: a number is a `float`, text a `string`, true or false a `bool`, and an object a `class`.

Each `get` call accepts a fallback, returned for a name the properties don't have or a value of another kind.

```haxe
var speed = layer.properties.getFloat("speed", 1);
var door = object.properties.getInt("target");
```

```haxe
var names(get, never):haxe.ds.ReadOnlyArray<String>
function hasProperty(name:String):Bool
function getType(name:String):String
function getPropertyType(name:String):String
function getString(name:String, ?fallback:String = ""):String
function getInt(name:String, ?fallback:Int = 0):Int
function getFloat(name:String, ?fallback:Float = 0.):Float
function getBool(name:String, ?fallback:Bool = false):Bool
function getColor(name:String, ?fallback:Int = 0):Int
function getMembers(name:String):Null<TiledProperties>
```

- `names`: Gets the properties' names, in the file's order.
- `hasProperty`: Returns whether the properties contain a name.
  - `name`: The property's name.
  - returns: True when a property has the name.
- `getType`: Returns a property's type, as Tiled writes it: `string`, `int`, `float`, `bool`, `color`, `file`, `object` or `class`.
  - `name`: The property's name.
  - returns: The type, or "" for a name the properties don't contain.
- `getPropertyType`: Returns the name of a property's custom type: an enum's or a class's, as Tiled's project names it.
  - `name`: The property's name.
  - returns: The custom type's name, or "" for a property of a plain type or a name the properties don't contain.
- `getString`: Returns a property's value as text: a `string`'s, a `file`'s resolved path, a `color` as written, and a number or a `bool` written out.
  - `name`: The property's name.
  - `fallback`: The text returned for a name the properties don't contain or a `class`.
  - returns: The text.
- `getInt`: Returns a property's value as a whole number: an `int`'s, an `object`'s id, a `float`'s whole part, or 1 or 0 for a `bool`.
  - `name`: The property's name.
  - `fallback`: The number returned for a name the properties don't contain or a value that isn't a number.
  - returns: The number.
- `getFloat`: Returns a property's value as a number: an `int`'s, a `float`'s or an `object`'s id.
  - `name`: The property's name.
  - `fallback`: The number returned for a name the properties don't contain or a value that isn't a number.
  - returns: The number.
- `getBool`: Returns a `bool` property's value.
  - `name`: The property's name.
  - `fallback`: The value returned for a name the properties don't contain or a property of another type.
  - returns: The value.
- `getColor`: Returns a `color` property's value as 0xAARRGGBB: `#RRGGBB` is opaque.
  - `name`: The property's name.
  - `fallback`: The color returned for a name the properties don't contain, a property of another type or a color left empty.
  - returns: The color.
- `getMembers`: Returns a `class` property's members, each a property of its own.
  - `name`: The property's name.
  - returns: The members, or null for a name the properties don't contain or a property of another type.

## TiledTile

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

## TiledTileset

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
