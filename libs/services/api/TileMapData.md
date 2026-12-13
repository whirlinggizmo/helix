# TileMapData

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/tilemaps/TileMapData.hx`](../src/helix/services/tilemaps/TileMapData.hx), `import helix.services.tilemaps.TileMapData;`
Types of other libraries it names: [`import helix.formats.tiled.TiledMap;`](../../formats/api/TiledMap.md).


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
