package helix.formats.tiled;

import haxe.ds.ReadOnlyArray;

/** Represents a Tiled tileset as a map uses it: an image cut into a grid of tiles, or a collection of images, a tile each, and the tiles
	it lists with their classes, properties, animations and collision shapes (`tiles`).

	A map's cells name a tile by its global id: the tileset's `firstGlobalId` plus the tile's id. A tileset's image is cut from its top
	left corner, `margin` pixels in, each tile `tileWidth` by `tileHeight` with `spacing` pixels between them, `columnCount` tiles a row
	(`getTileX` and `getTileY`). A collection of images has a tile for each image, listed in `tiles`, and `imagePath` is empty.

	A tileset is embedded in its map, or a `.tsj` file of its own that `read` reads (`TiledMap.missingTilesets`). */
class TiledTileset {
	/** Gets the tileset's name. */
	public final name:String;

	/** Gets the tileset's class: empty when it doesn't have one. */
	public final className:String;

	/** Gets the path of the tileset's own `.tsj` file: empty for a tileset embedded in its map. */
	public final path:String;

	/** Gets the global id of the tileset's first tile in the map: a tile's global id is this plus the tile's id. */
	public final firstGlobalId:Int;

	/** Gets a tile's width in the tileset's image, in pixels; for a collection of images, the widest image's. */
	public final tileWidth:Int;

	/** Gets a tile's height in the tileset's image, in pixels; for a collection of images, the tallest image's. */
	public final tileHeight:Int;

	/** Gets the count of the tileset's tiles. */
	public final tileCount:Int;

	/** Gets the count of tiles a row of the tileset's image contains: 0 for a collection of images. */
	public final columnCount:Int;

	/** Gets the pixels around the image's edge before the first tile. */
	public final margin:Int;

	/** Gets the pixels between two tiles of the image. */
	public final spacing:Int;

	/** Gets the path of the tileset's image, resolved against the directory of the file the tileset is in: empty for a collection of
		images. */
	public final imagePath:String;

	/** Gets the width of the tileset's image, in pixels: 0 for a collection of images. */
	public final imageWidth:Int;

	/** Gets the height of the tileset's image, in pixels: 0 for a collection of images. */
	public final imageHeight:Int;

	/** Gets the color of the image drawn transparent, 0xAARRGGBB: 0 when the tileset doesn't name one. */
	public final transparentColor:Int;

	/** Gets the tiles' offset from their cell when drawn, in pixels to the right (Tiled's drawing offset). */
	public final tileOffsetX:Int;

	/** Gets the tiles' offset from their cell when drawn, in pixels downward. */
	public final tileOffsetY:Int;

	/** Gets how a tile object is placed at its `x` and `y`, as Tiled writes it: `unspecified` (the bottom left corner in an orthogonal
		map, the bottom middle in an isometric one), `topleft`, `top`, `topright`, `left`, `center`, `right`, `bottomleft`, `bottom` or
		`bottomright`. */
	public final objectAlignment:String;

	/** Gets the size a tile is drawn at in a map, as Tiled writes it: `tile` (its own size) or `grid` (the map's cell size). */
	public final tileRenderSize:String;

	/** Gets how a tile drawn at the map's cell size fills the cell, as Tiled writes it: `stretch` or `preserve-aspect-fit`. */
	public final fillMode:String;

	/** Gets the tileset's custom properties. */
	public final properties:TiledProperties;

	/** Gets the tiles the tileset lists, in the file's order: each with a class, properties, an animation, collision shapes or an image of
		its own. */
	public final tiles:ReadOnlyArray<TiledTile>;

	// Each listed tile's index in tiles, by its id.
	final tileIndices = new Map<Int, Int>();

	/** Reads a tileset's own `.tsj` file.

		@param text  The file's text.
		@param path  The file's path, against whose directory the paths of its images are resolved.
		@param firstGlobalId  The global id of its first tile in the map that names it (its `firstgid` there).
		@return  The tileset.
		@throws String  The text isn't JSON, or isn't a tileset Tiled writes, which the message names. */
	public static function read(text:String, path:String, firstGlobalId:Int):TiledTileset {
		var json = TiledJson.parse(text, path);
		var type = TiledJson.text(json, "type", "tileset");
		if (type != "tileset")
			throw '$path is a $type, not a tileset';
		return new TiledTileset(json, path, path, firstGlobalId);
	}

	// Reads a tileset's JSON: its own file's (path its path), or embedded in a map (path empty), the paths it names resolved against the
	// directory of the file it is in.
	function new(json:Dynamic, file:String, path:String, firstGlobalId:Int) {
		var directory = haxe.io.Path.directory(file);
		var where = path == "" ? 'tileset ${TiledJson.text(json, "name")}' : path;
		try {
			this.path = path;
			this.firstGlobalId = firstGlobalId;
			name = TiledJson.text(json, "name");
			className = TiledJson.text(json, "class");
			tileWidth = TiledJson.required(json, "tilewidth");
			tileHeight = TiledJson.required(json, "tileheight");
			tileCount = TiledJson.whole(json, "tilecount");
			columnCount = TiledJson.whole(json, "columns");
			margin = TiledJson.whole(json, "margin");
			spacing = TiledJson.whole(json, "spacing");
			var image = TiledJson.text(json, "image");
			imagePath = image == "" ? "" : TiledJson.resolve(directory, image);
			imageWidth = TiledJson.whole(json, "imagewidth");
			imageHeight = TiledJson.whole(json, "imageheight");
			transparentColor = TiledJson.color(json, "transparentcolor", 0);
			var offset:Dynamic = TiledJson.field(json, "tileoffset");
			tileOffsetX = TiledJson.whole(offset, "x");
			tileOffsetY = TiledJson.whole(offset, "y");
			objectAlignment = TiledJson.text(json, "objectalignment", "unspecified");
			tileRenderSize = TiledJson.text(json, "tilerendersize", "tile");
			fillMode = TiledJson.text(json, "fillmode", "stretch");
			properties = TiledProperties.read(json, directory);
			if (tileWidth < 1 || tileHeight < 1 || tileCount < 0 || columnCount < 0 || margin < 0 || spacing < 0)
				throw 'its tile size, count, columns, margin or spacing is out of range';
			if (image != "" && columnCount < 1 && tileCount > 0)
				throw 'its image doesn\'t have a column of tiles';
			var listed:Array<TiledTile> = [];
			// The tiles read after the fields they're cut by.
			tiles = listed;
			for (t in TiledJson.list(json, "tiles")) {
				var tile = new TiledTile(t, directory, this);
				if (tileIndices.exists(tile.id))
					throw 'it lists tile ${tile.id} twice';
				if (image == "" && tile.imagePath == "")
					throw 'tile ${tile.id} of its collection of images doesn\'t have an image';
				tileIndices.set(tile.id, listed.length);
				listed.push(tile);
			}
		} catch (e:String) {
			throw '$where: $e';
		}
	}

	// Reads a tileset embedded in a map.

	@:allow(helix.formats.tiled)
	static function embedded(json:Dynamic, mapPath:String, firstGlobalId:Int):TiledTileset
		return new TiledTileset(json, mapPath, "", firstGlobalId);

	/** Returns whether a global id is one of the tileset's tiles. The flip bits are ignored.

		@param globalId  The global id, as a cell or a tile object has it.
		@return  True when the id is one of the tileset's tiles. */
	public function hasGlobalId(globalId:Int):Bool {
		var id = (globalId & TiledMap.ID_MASK) - firstGlobalId;
		if (id < 0)
			return false;
		return imagePath != "" ? id < tileCount : tileIndices.exists(id);
	}

	/** Returns a tile the tileset lists.

		@param tileId  The tile's id in the tileset.
		@return  The tile, or null when the tileset doesn't list it. */
	public function findTile(tileId:Int):Null<TiledTile> {
		var i = tileIndices.get(tileId);
		return i == null ? null : tiles[i];
	}

	/** Returns the left edge of a tile in the tileset's image.

		@param tileId  The tile's id in the tileset.
		@return  The edge, in pixels: 0 for a collection of images. */
	public function getTileX(tileId:Int):Int
		return columnCount > 0 ? margin + (tileId % columnCount) * (tileWidth + spacing) : 0;

	/** Returns the top edge of a tile in the tileset's image.

		@param tileId  The tile's id in the tileset.
		@return  The edge, in pixels: 0 for a collection of images. */
	public function getTileY(tileId:Int):Int
		return columnCount > 0 ? margin + Std.int(tileId / columnCount) * (tileHeight + spacing) : 0;
}
