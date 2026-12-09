package helix.services.tilemaps;

import haxe.io.Bytes;
import helix.formats.text.Utf8Text;
import helix.formats.tiled.TiledLayer;
import helix.formats.tiled.TiledMap;
import helix.log.Log;
import helix.services.assets.Assets;
import helix.services.images.ImageData;
import helix.services.images.Images;

/** Provides tile maps by path: a map created in Tiled, saved as JSON (`.tmj`), read through the assets with the tilesets in `.tsj` files
	of their own it names, and the images its tilesets, tiles and image layers name, decoded, as one `TileMapData`.

	The map and its tilesets are read by helix-formats' `TiledMap`. A tileset that can't be read fails the load. An image that can't be
	read or decoded is null in the data, and logged. An image is decoded for each transparent color it is drawn with, and the pixels of that color's red,
	green and blue are rendered transparent, whatever their alpha.

	Its results arrive as the assets and images it reads through are polled.

	```haxe
	var maps = new TileMaps(assets, images);
	maps.loadTiled("maps/level1.tmj", data -> level = data);
	``` */
class TileMaps {
	final assets:Assets;
	final images:Images;

	/** Creates the tile maps over the assets they are located in and the images that decode theirs.

		@param assets  The assets the files are read through.
		@param images  The images a map's images are decoded by. */
	public function new(assets:Assets, images:Images) {
		this.assets = assets;
		this.images = images;
	}

	/** Loads a Tiled map (`.tmj`), the tilesets it names in `.tsj` files of their own, and its images.

		One of `loaded` or `failed` is called once, at a later poll, never during this call. The map is read first, then each tileset in a
		file of its own, then each image.
		@param path  The map's file, as the assets name it.
		@param loaded  Receives the map's data.
		@param failed  Optional. Receives why it couldn't be loaded: the map or a tileset that can't be read, naming the file. When omitted,
			the failure is logged.
		@return  A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything. */
	public function loadTiled(path:String, loaded:TileMapData->Void, ?failed:String->Void):Void->Void {
		var aborted = false, finished = false, aborts:Array<Void->Void> = [];
		function fail(message:String):Void {
			if (aborted || finished)
				return;
			finished = true;
			for (abort in aborts)
				abort();
			if (failed != null)
				failed(message);
			else
				Log.warn(message, "tilemaps");
		}
		aborts.push(assets.read(path, bytes -> {
			if (aborted)
				return;
			var map = try TiledMap.read(text(bytes, path), path) catch (e:String) {
				fail(e);
				return;
			}
			function decode():Void {
				var paths:Array<String> = [], colors:Array<Int> = [];
				function name(imagePath:String, color:Int):Void {
					if (imagePath == "")
						return;
					for (i in 0...paths.length)
						if (paths[i] == imagePath && colors[i] == color)
							return;
					paths.push(imagePath);
					colors.push(color);
				}
				var tilesets = map.tilesets;
				for (tileset in tilesets)
					name(tileset.imagePath, tileset.transparentColor);
				for (tileset in tilesets)
					for (tile in tileset.tiles)
						name(tile.imagePath, 0);
				function layers(list:haxe.ds.ReadOnlyArray<TiledLayer>):Void
					for (layer in list) {
						name(layer.imagePath, layer.transparentColor);
						layers(layer.layers);
					}
				layers(map.layers);
				var decoded:Array<Null<ImageData>> = [for (_ in paths) null];
				var waiting = paths.length + 1;
				function done():Void {
					if (--waiting > 0 || aborted || finished)
						return;
					finished = true;
					loaded(new TileMapData(path, map, paths, colors, decoded));
				}
				for (i => imagePath in paths)
					aborts.push(images.load(imagePath, image -> {
						if (colors[i] != 0)
							clearColor(image, colors[i]);
						decoded[i] = image;
						done();
					}, message -> {
						Log.warn('$path: ' + (StringTools.startsWith(message, imagePath) ? message : '$imagePath: $message'), "tilemaps");
						done();
					}));
				done();
			}
			var missing = map.missingTilesets;
			var waiting = missing.length;
			if (waiting == 0) {
				decode();
				return;
			}
			for (tileset in missing)
				aborts.push(assets.read(tileset.path, (bytes:Bytes) -> {
					if (aborted || finished)
						return;
					try
						map.setTileset(tileset.tilesetIndex, text(bytes, tileset.path))
					catch (e:String) {
						fail('$path: $e');
						return;
					}
					if (--waiting == 0)
						decode();
				},
					message -> fail('$path: tileset ' + (StringTools.startsWith(message, tileset.path) ? message : '${tileset.path}: $message'))));
		}, fail));
		return () -> {
			aborted = true;
			for (abort in aborts)
				abort();
		};
	}

	// The pixels of a color's red, green and blue rendered transparent, whatever their alpha, as Tiled draws an image's transparent color.
	static function clearColor(image:ImageData, color:Int):Void {
		var pixels = image.pixels,
			r = (color >> 16) & 0xff,
			g = (color >> 8) & 0xff,
			b = color & 0xff;
		for (i in 0...image.width * image.height) {
			var at = i * 4;
			if (pixels.get(at) == r && pixels.get(at + 1) == g && pixels.get(at + 2) == b)
				pixels.setInt32(at, 0);
		}
	}

	// A file's text, read as UTF-8 without a byte-order mark at its start.
	static function text(bytes:Bytes, path:String):String {
		var start = bytes.length >= 3 && bytes.get(0) == 0xEF && bytes.get(1) == 0xBB && bytes.get(2) == 0xBF ? 3 : 0;
		return try Utf8Text.decode(bytes, start, bytes.length - start) catch (e:String) throw '$path isn\'t UTF-8 text: $e';
	}
}
