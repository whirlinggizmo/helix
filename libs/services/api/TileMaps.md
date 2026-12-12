# TileMaps

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/tilemaps/TileMaps.hx`](../src/helix/services/tilemaps/TileMaps.hx), `import helix.services.tilemaps.TileMaps;`

Provides tile maps by path: a map created in Tiled, saved as JSON (`.tmj`), read through the assets with the tilesets in `.tsj` files of their own it names, and the images its tilesets, tiles and image layers name, decoded, as one `TileMapData`.

The map and its tilesets are read by helix-formats' `TiledMap`. A tileset that can't be read fails the load. An image that can't be read or decoded is null in the data, and logged. An image is decoded for each transparent color it is drawn with, and the pixels of that color's red, green and blue are rendered transparent, whatever their alpha.

Its results arrive as the assets and images it reads through are polled.

```haxe
var maps = new TileMaps(assets, images);
maps.loadTiled("maps/level1.tmj", data -> level = data);
```

```haxe
function new(assets:Assets, images:Images)
function loadTiled(path:String, loaded:TileMapData -> Void, ?failed:String -> Void):() -> Void
```

- `new`: Creates the tile maps over the assets they are located in and the images that decode theirs.
  - `assets`: The assets the files are read through.
  - `images`: The images a map's images are decoded by.
- `loadTiled`: Loads a Tiled map (`.tmj`), the tilesets it names in `.tsj` files of their own, and its images.
  - `path`: The map's file, as the assets name it.
  - `loaded`: Receives the map's data.
  - `failed`: Optional. Receives why it couldn't be loaded: the map or a tileset that can't be read, naming the file. When omitted, the failure is logged.
  - returns: A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything.

  One of `loaded` or `failed` is called once, at a later poll, never during this call. The map is read first, then each tileset in a file of its own, then each image.
