package helix.services.tilemaps;

import haxe.ds.ReadOnlyArray;
import helix.formats.tiled.TiledMap;
import helix.services.images.ImageData;

/** Represents a tile map as `TileMaps` reads it: the map's data with every tileset read, and the images its tilesets, its tiles and its
	image layers name, decoded.

	The map is helix-formats' `TiledMap`: its layers, cells, objects, tilesets and properties. Each image the map names is loaded once for
	each transparent color it is drawn with, and is located by `findImage`. A map's data is shared by whatever draws it: an engine copies
	the cells it changes. */
class TileMapData {
	/** Gets the file the map was read from, as the assets name it. */
	public final path:String;

	/** Gets the map, its tilesets in files of their own read. */
	public final map:TiledMap;

	/** Gets each image's path, in the order the map first names it: the tilesets' images, then the images of the tiles of its collections
		of images, then its image layers' images, a group's in its place. */
	public final imagePaths:ReadOnlyArray<String>;

	/** Gets the color drawn transparent in each image, beside it in `imagePaths`, 0xAARRGGBB: 0 when the image is drawn as it is. */
	public final transparentColors:ReadOnlyArray<Int>;

	/** Gets the images, beside their paths in `imagePaths`, decoded with the transparent color's pixels rendered transparent; null for one
		that couldn't be read or decoded (the failure logged). */
	public final images:ReadOnlyArray<Null<ImageData>>;

	@:allow(helix.services.tilemaps)
	function new(path:String, map:TiledMap, imagePaths:Array<String>, transparentColors:Array<Int>, images:Array<Null<ImageData>>) {
		this.path = path;
		this.map = map;
		this.imagePaths = imagePaths;
		this.transparentColors = transparentColors;
		this.images = images;
	}

	/** Returns the index of an image the map names: a tileset's `imagePath`, a tile's or an image layer's, with the transparent color the
		tileset or the layer names.

		@param path  The image's path, as the map's data has it.
		@param transparentColor  The color drawn transparent: the tileset's or the image layer's `transparentColor`, 0 for a tile's own
			image.
		@return  The image's index in `images`, or -1 when the map doesn't name the image. */
	public function findImage(path:String, transparentColor:Int = 0):Int {
		for (i in 0...imagePaths.length)
			if (imagePaths[i] == path && transparentColors[i] == transparentColor)
				return i;
		return -1;
	}
}
