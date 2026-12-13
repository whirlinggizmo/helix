# TileMap2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/TileMap2d.hx`](../src/helix/gyre/TileMap2d.hx), `import helix.gyre.TileMap2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.services.tilemaps.TileMapData;`](../../../libs/services/api/TileMapData.md).


Represents a map created in Tiled in a 2D layer: a child node for each of the map's layers, in their order, a tile layer's cells read and set, and an object layer's objects read.

Each of the map's layers is a child of its kind: a `TileLayer2d`, an `ObjectLayer2d`, an `ImageLayer2d`, or a `Node2d` for a group, its own layers under it, each named as the map names it (`findTileLayer`, `findObjectLayer`, `findImageLayer`). A layer's offset is its node's position, its opacity and visibility the node's, and its tint and parallax its node's own, multiplied by its groups'. The map's pixels are the node's local units: a cell is `tileWidth` by `tileHeight` of them, from the map's top left corner.

The map's layers are created when its data is ready, at the first frame drawn or the first member read after, and nodes the application adds under the map follow them. A map loaded again creates its layers again: the cells set are discarded, and the layers' nodes are other nodes. While the data loads, and after its load failed, the map doesn't have layers. Only an orthogonal map's tiles are drawn: an isometric, staggered or hexagonal map's layers are created and read, its image layers drawn, and its tiles not, logged.

```haxe
var map = world.root.add(new TileMap2d(resources.loadTileMapData("maps/level1.tmj")));
var walls = map.findTileLayer("walls");
if (walls.getCell(walls.getColumnAt(x), walls.getRowAt(y)) != 0) blocked = true;
```

```haxe
function new(?dataHandle:ResourceHandle<TileMapData>)
var dataHandle(default, set):ResourceHandle<TileMapData>
var tileWidth(get, never):Int
var tileHeight(get, never):Int
var layers(get, never):haxe.ds.ReadOnlyArray<Node2d>
function findTileLayer(name:String):Null<TileLayer2d>
function findObjectLayer(name:String):Null<ObjectLayer2d>
function findImageLayer(name:String):Null<ImageLayer2d>
```

- `new`: Creates a map.
  - `dataHandle`: Optional. The map's data, from `Resources.loadTileMapData`.
- `dataHandle`: Gets or sets the map's data, from `Resources.loadTileMapData`. The map retains it. Another data creates the map's layers again.
- `tileWidth`: Gets a cell's width, in the map's pixels: 0 until the data is ready.
- `tileHeight`: Gets a cell's height, in the map's pixels: 0 until the data is ready.
- `layers`: Gets the map's layers' nodes at the top, in the map's order: a group's own layers are its node's children. Empty until the data is ready.
- `findTileLayer`: Returns the first tile layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name, as the map names it.
  - returns: The layer, or null when there isn't one or the data isn't ready.
- `findObjectLayer`: Returns the first object layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name, as the map names it.
  - returns: The layer, or null when there isn't one or the data isn't ready.
- `findImageLayer`: Returns the first image layer of a name, the groups' layers searched in their place.
  - `name`: The layer's name, as the map names it.
  - returns: The layer, or null when there isn't one or the data isn't ready.
