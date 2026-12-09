package helix.formats.tiled;

import haxe.ds.ReadOnlyArray;

/** Represents a map created in Tiled, read from its JSON (`.tmj`): its grid, its layers, its tilesets and its properties, as plain data.

	`read` accepts the map's text and its path. A tileset embedded in the map is read then; one in a `.tsj` file of its own is listed in
	`missingTilesets`, its path resolved against the map's, for the caller to read and pass to `setTileset`. `tilesets` throws while one is
	missing. A tileset saved as Tiled's XML (`.tsx`) isn't read, and a map saved as XML (`.tmx`) isn't either.

	Every orientation is read: orthogonal, isometric, staggered and hexagonal, with their stagger and hexagon fields. A tile layer's data is
	read as an array of global ids, or base64 uncompressed, zlib or gzip; data compressed with Zstandard throws. An infinite map's chunks
	are read into one grid for each layer, its first column and row where its chunks start (`TiledLayer.firstColumn`).

	A cell's global id names a tileset's tile (`findTileset`, `findTile`) in its low bits (`ID_MASK`), and the tile's flips in its high
	bits: `FLIPPED_HORIZONTALLY`, `FLIPPED_VERTICALLY` and `FLIPPED_DIAGONALLY`, and in a hexagonal map `ROTATED_HEXAGONAL_120`. A tile is
	flipped across its diagonal from its top left corner first, then horizontally, then vertically.

	```haxe
	var map = TiledMap.read(text, "maps/level1.tmj");
	for (missing in map.missingTilesets)
		map.setTileset(missing.tilesetIndex, fetched(missing.path));
	var ground = map.findLayer("ground");
	var tile = map.findTile(ground.getCell(3, 4));
	``` */
class TiledMap {
	/** The bits of a global id that are its tile's id plus its tileset's `firstGlobalId`: the others are its flips. */
	public static inline final ID_MASK = 0x0fffffff;

	/** The bit of a global id that flips its tile horizontally, left for right. */
	public static inline final FLIPPED_HORIZONTALLY = 0x80000000;

	/** The bit of a global id that flips its tile vertically, top for bottom. */
	public static inline final FLIPPED_VERTICALLY = 0x40000000;

	/** The bit of a global id that flips its tile across its diagonal from its top left corner to its bottom right, in an orthogonal or
		isometric map; in a hexagonal map, that turns it by 60 degrees. */
	public static inline final FLIPPED_DIAGONALLY = 0x20000000;

	/** The bit of a global id that turns its tile by 120 degrees, in a hexagonal map. */
	public static inline final ROTATED_HEXAGONAL_120 = 0x10000000;

	/** Gets the map's path, as `read` accepted it. */
	public final path:String;

	/** Gets the map's orientation, as Tiled writes it: `orthogonal`, `isometric`, `staggered` or `hexagonal`. */
	public final orientation:String;

	/** Gets the order Tiled draws the map's tiles in, as Tiled writes it: `right-down`, `right-up`, `left-down` or `left-up`. */
	public final renderOrder:String;

	/** Gets a value indicating whether the map is infinite: its tile layers' cells are read from their chunks. */
	public final infinite:Bool;

	/** Gets the count of the map's columns, as the file writes it. */
	public final columnCount:Int;

	/** Gets the count of the map's rows, as the file writes it. */
	public final rowCount:Int;

	/** Gets a cell's width, in pixels. */
	public final tileWidth:Int;

	/** Gets a cell's height, in pixels. */
	public final tileHeight:Int;

	/** Gets the length of a hexagon's side, in pixels, in a hexagonal map: 0 otherwise. */
	public final hexSideLength:Int;

	/** Gets the axis a staggered or hexagonal map staggers, as Tiled writes it: `x` or `y`. */
	public final staggerAxis:String;

	/** Gets which rows or columns a staggered or hexagonal map shifts, as Tiled writes it: `odd` or `even`. */
	public final staggerIndex:String;

	/** Gets the place in the map at which a layer's parallax doesn't move it, in pixels to the right. */
	public final parallaxOriginX:Float;

	/** Gets the place in the map at which a layer's parallax doesn't move it, in pixels downward. */
	public final parallaxOriginY:Float;

	/** Gets the map's background color, 0xAARRGGBB: 0 when it doesn't have one. */
	public final backgroundColor:Int;

	/** Gets the map's class: empty when it doesn't have one. */
	public final className:String;

	/** Gets the map's custom properties. */
	public final properties:TiledProperties;

	/** Gets the map's layers, in their order: the first is drawn under the others. */
	public final layers:ReadOnlyArray<TiledLayer>;

	/** Gets the map's tilesets, in the file's order, those in files of their own read by `setTileset`.

		@throws String  A tileset in a file of its own is still missing (`missingTilesets`), which the message names. */
	public var tilesets(get, never):ReadOnlyArray<TiledTileset>;

	/** Gets the tilesets in `.tsj` files of their own that are still missing, each its index in `tilesets` (`tilesetIndex`) and its file's
		path, resolved against the map's directory. Empty once every tileset is read. */
	public var missingTilesets(get, never):Array<{tilesetIndex:Int, path:String}>;

	final readTilesets:Array<Null<TiledTileset>> = [];
	final sources:Array<String> = [];
	final firstGlobalIds:Array<Int> = [];

	/** Reads a map's JSON (`.tmj`).

		Tilesets embedded in the map are read now; those in files of their own are listed in `missingTilesets`.

		@param text  The file's text.
		@param path  The file's path, against whose directory the paths of its tilesets and images are resolved.
		@return  The map.
		@throws String  The text isn't JSON or isn't a map Tiled writes, a layer's data can't be read, or a tileset is Tiled's XML
			(`.tsx`), which the message names. */
	public static function read(text:String, path:String):TiledMap
		return new TiledMap(TiledJson.parse(text, path), path);

	function new(json:Dynamic, path:String) {
		this.path = path;
		var directory = haxe.io.Path.directory(path);
		try {
			var type = TiledJson.text(json, "type", "map");
			if (type != "map")
				throw 'it is a $type, not a map';
			orientation = TiledJson.text(json, "orientation", "orthogonal");
			renderOrder = TiledJson.text(json, "renderorder", "right-down");
			infinite = TiledJson.flag(json, "infinite", false);
			columnCount = TiledJson.required(json, "width");
			rowCount = TiledJson.required(json, "height");
			tileWidth = TiledJson.required(json, "tilewidth");
			tileHeight = TiledJson.required(json, "tileheight");
			if (columnCount < 0 || rowCount < 0 || tileWidth < 1 || tileHeight < 1)
				throw 'its size or its cells\' size is out of range';
			hexSideLength = TiledJson.whole(json, "hexsidelength");
			staggerAxis = TiledJson.text(json, "staggeraxis");
			staggerIndex = TiledJson.text(json, "staggerindex");
			parallaxOriginX = TiledJson.number(json, "parallaxoriginx");
			parallaxOriginY = TiledJson.number(json, "parallaxoriginy");
			backgroundColor = TiledJson.color(json, "backgroundcolor", 0);
			className = TiledJson.text(json, "class");
			properties = TiledProperties.read(json, directory);
			for (i => t in TiledJson.list(json, "tilesets")) {
				var first = TiledJson.required(t, "firstgid");
				if (first < 1)
					throw 'tileset $i\'s firstgid $first is less than 1';
				var source = TiledJson.text(t, "source");
				if (StringTools.endsWith(source.toLowerCase(), ".tsx"))
					throw 'tileset $source is Tiled\'s XML, which isn\'t read: export it as JSON (.tsj)';
				firstGlobalIds.push(first);
				sources.push(source == "" ? "" : TiledJson.resolve(directory, source));
				readTilesets.push(source == "" ? TiledTileset.embedded(t, path, first) : null);
			}
			layers = [for (l in TiledJson.list(json, "layers")) new TiledLayer(l, directory)];
		} catch (e:String) {
			throw StringTools.startsWith(e, path) ? e : '$path: $e';
		}
	}

	/** Sets a tileset in a file of its own to that file's text, read as `TiledTileset.read` reads it.

		@param tilesetIndex  The tileset's index, as `missingTilesets` lists it.
		@param text  The `.tsj` file's text.
		@throws String  The index is out of range or names an embedded tileset, or the text isn't a tileset, which the message names. */
	public function setTileset(tilesetIndex:Int, text:String):Void {
		if (tilesetIndex < 0 || tilesetIndex >= sources.length)
			throw 'Tileset $tilesetIndex doesn\'t exist';
		if (sources[tilesetIndex] == "")
			throw 'Tileset $tilesetIndex is embedded in the map';
		readTilesets[tilesetIndex] = TiledTileset.read(text, sources[tilesetIndex], firstGlobalIds[tilesetIndex]);
	}

	function get_tilesets():ReadOnlyArray<TiledTileset> {
		for (i in 0...readTilesets.length)
			if (readTilesets[i] == null)
				throw '$path: tileset ${sources[i]} is missing';
		return cast readTilesets;
	}

	function get_missingTilesets():Array<{tilesetIndex:Int, path:String}>
		return [
			for (i in 0...sources.length)
				if (readTilesets[i] == null) {tilesetIndex: i, path: sources[i]}
		];

	/** Returns the index of the tileset a global id's tile is in. The flip bits are ignored.

		@param globalId  The global id, as a cell or a tile object has it.
		@return  The tileset's index in `tilesets`, or -1 for 0, an id outside every tileset, or a tileset still missing. */
	public function findTileset(globalId:Int):Int {
		var id = globalId & ID_MASK, found = -1, first = 0;
		if (id == 0)
			return -1;
		// The tileset of the largest first id at or below the id, as Tiled has it.
		for (i in 0...firstGlobalIds.length)
			if (firstGlobalIds[i] <= id && firstGlobalIds[i] >= first) {
				found = i;
				first = firstGlobalIds[i];
			}
		if (found < 0 || readTilesets[found] == null || !readTilesets[found].hasGlobalId(id))
			return -1;
		return found;
	}

	/** Returns the tile a global id names, as its tileset lists it. The flip bits are ignored.

		@param globalId  The global id, as a cell or a tile object has it.
		@return  The tile, or null when its tileset doesn't list it (it doesn't have a class, properties, an animation, collision shapes
			or an image of its own), or for 0 or an id outside every tileset. */
	public function findTile(globalId:Int):Null<TiledTile> {
		var i = findTileset(globalId);
		if (i < 0)
			return null;
		var tileset = readTilesets[i];
		return tileset.findTile((globalId & ID_MASK) - tileset.firstGlobalId);
	}

	/** Returns the first layer of a name, the groups' layers searched in their place.

		@param name  The layer's name.
		@return  The layer, or null when there isn't one. */
	public function findLayer(name:String):Null<TiledLayer> {
		function inside(list:ReadOnlyArray<TiledLayer>):Null<TiledLayer> {
			for (layer in list) {
				if (layer.name == name)
					return layer;
				var found = inside(layer.layers);
				if (found != null)
					return found;
			}
			return null;
		}
		return inside(layers);
	}
}
