# helix.services.tilemaps

[Back to the library](README.md)

## TileMapData

*class* in [`libs/services/src/helix/services/tilemaps/TileMapData.hx`](../src/helix/services/tilemaps/TileMapData.hx), `import helix.services.tilemaps.TileMapData;`

Represents a tile map as `TileMaps` reads it: the map's data with every tileset read, and the images its tilesets, its tiles and its image layers name, decoded.

The map is helix-formats' `TiledMap`: its layers, cells, objects, tilesets and properties. Each image the map names is loaded once for each transparent color it is drawn with, and is located by `findImage`. A map's data is shared by whatever draws it: an engine copies the cells it changes.

```haxe
final path:String
final map:TiledMap
final imagePaths:haxe.ds.ReadOnlyArray<String>
final transparentColors:haxe.ds.ReadOnlyArray<Int>
final images:haxe.ds.ReadOnlyArray<Null<ImageData>>
function findImage(path:String, ?transparentColor:Int = 0):Int
```

- `path`: Gets the file the map was read from, as the assets name it.
- `map`: Gets the map, its tilesets in files of their own read.
- `imagePaths`: Gets each image's path, in the order the map first names it: the tilesets' images, then the images of the tiles of its collections of images, then its image layers' images, a group's in its place.
- `transparentColors`: Gets the color drawn transparent in each image, beside it in `imagePaths`, 0xAARRGGBB: 0 when the image is drawn as it is.
- `images`: Gets the images, beside their paths in `imagePaths`, decoded with the transparent color's pixels rendered transparent; null for one that couldn't be read or decoded (the failure logged).
- `findImage`: Returns the index of an image the map names: a tileset's `imagePath`, a tile's or an image layer's, with the transparent color the tileset or the layer names.
  - `path`: The image's path, as the map's data has it.
  - `transparentColor`: The color drawn transparent: the tileset's or the image layer's `transparentColor`, 0 for a tile's own image.
  - returns: The image's index in `images`, or -1 when the map doesn't name the image.

## TileMaps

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
