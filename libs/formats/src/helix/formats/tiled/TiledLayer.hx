package helix.formats.tiled;

import haxe.ds.ReadOnlyArray;

/** Represents a layer of a Tiled map: its kind and what it contains, its name, visibility, opacity, offset, parallax, tint and
	properties.

	A map's layers are drawn in their order, the first under the others, and a group's layers in its place, its offset, opacity,
	visibility, tint and parallax applied to them as well as their own. Each kind's own fields are empty or 0 for the other kinds: a tile
	layer has `cells`, an object layer `objects`, an image layer `imagePath`, and a group `layers`. */
class TiledLayer {
	/** Gets what the layer contains. */
	public final kind:TiledLayerKind;

	/** Gets the layer's id, unique in its map; 0 when the file doesn't write one. */
	public final id:Int;

	/** Gets the layer's name. */
	public final name:String;

	/** Gets the layer's class: empty when it doesn't have one. */
	public final className:String;

	/** Gets a value indicating whether the layer is shown. */
	public final visible:Bool;

	/** Gets the layer's opacity, from 0 to 1. */
	public final opacity:Float;

	/** Gets the layer's offset from its group's place, in pixels to the right. */
	public final offsetX:Float;

	/** Gets the layer's offset from its group's place, in pixels downward. */
	public final offsetY:Float;

	/** Gets how far the layer moves on x for a move of the view, multiplied by its group's: 1 moves with the map, 0.5 at half the speed,
		0 stays in place. */
	public final parallaxX:Float;

	/** Gets how far the layer moves on y for a move of the view, multiplied by its group's. */
	public final parallaxY:Float;

	/** Gets the color the layer's tiles and images are multiplied by, 0xAARRGGBB: opaque white by default. */
	public final tint:Int;

	/** Gets the layer's custom properties. */
	public final properties:TiledProperties;

	/** Gets a tile layer's first column: negative or past 0 for an infinite map's layer, whose cells are its chunks' union; 0 otherwise. */
	public final firstColumn:Int;

	/** Gets a tile layer's first row. */
	public final firstRow:Int;

	/** Gets the count of a tile layer's columns. */
	public final columnCount:Int;

	/** Gets the count of a tile layer's rows. */
	public final rowCount:Int;

	/** Gets a tile layer's cells, row by row from the top, each its global tile id with its flip bits (`TiledMap.ID_MASK`); 0 for an empty
		cell. The cell at a column and row is at `(row - firstRow) * columnCount + column - firstColumn`. */
	public final cells:ReadOnlyArray<Int>;

	/** Gets an object layer's objects, in the file's order. */
	public final objects:ReadOnlyArray<TiledObject>;

	/** Gets the order an object layer's objects are drawn in, as Tiled writes it: `topdown` (by their y) or `index` (in their order). */
	public final drawOrder:String;

	/** Gets the path of an image layer's image, resolved against the map's directory: empty for another kind, or an image layer without
		an image. */
	public final imagePath:String;

	/** Gets the width of an image layer's image, in pixels, as the file writes it: 0 when it doesn't. */
	public final imageWidth:Int;

	/** Gets the height of an image layer's image, in pixels, as the file writes it: 0 when it doesn't. */
	public final imageHeight:Int;

	/** Gets a value indicating whether an image layer's image is repeated across the map. */
	public final repeatX:Bool;

	/** Gets a value indicating whether an image layer's image is repeated down the map. */
	public final repeatY:Bool;

	/** Gets the color of an image layer's image drawn transparent, 0xAARRGGBB: 0 when the layer doesn't name one. */
	public final transparentColor:Int;

	/** Gets a group's layers, in their order. */
	public final layers:ReadOnlyArray<TiledLayer>;

	// Reads a layer's JSON, the paths it names resolved against the map's directory.

	@:allow(helix.formats.tiled)
	function new(json:Dynamic, directory:String) {
		if (!TiledJson.isRecord(json))
			throw 'a layer isn\'t a JSON object';
		name = TiledJson.text(json, "name");
		try {
			var type = TiledJson.text(json, "type");
			kind = switch type {
				case "tilelayer": Tiles;
				case "objectgroup": Objects;
				case "imagelayer": Image;
				case "group": Group;
				case _: throw 'its type "$type" isn\'t tilelayer, objectgroup, imagelayer or group';
			}
			id = TiledJson.whole(json, "id");
			className = TiledJson.text(json, "class");
			visible = TiledJson.flag(json, "visible", true);
			opacity = TiledJson.number(json, "opacity", 1);
			offsetX = TiledJson.number(json, "offsetx");
			offsetY = TiledJson.number(json, "offsety");
			parallaxX = TiledJson.number(json, "parallaxx", 1);
			parallaxY = TiledJson.number(json, "parallaxy", 1);
			tint = TiledJson.color(json, "tintcolor", 0xffffffff);
			properties = TiledProperties.read(json, directory);
			var first = 0, top = 0, columns = 0, rows = 0, read:Array<Int> = [];
			if (kind == Tiles) {
				var encoding = TiledJson.text(json, "encoding"),
					compression = TiledJson.text(json, "compression");
				var chunks:Dynamic = TiledJson.field(json, "chunks");
				if (chunks == null) {
					first = TiledJson.whole(json, "startx");
					top = TiledJson.whole(json, "starty");
					columns = TiledJson.required(json, "width");
					rows = TiledJson.required(json, "height");
					if (columns < 0 || rows < 0)
						throw 'its size is negative';
					read = TiledJson.cells(TiledJson.field(json, "data"), encoding, compression, columns * rows, "its data");
				} else {
					var list = TiledJson.list(json, "chunks");
					var left = 0x7fffffff,
						upper = 0x7fffffff,
						right = -0x7fffffff,
						bottom = -0x7fffffff;
					for (chunk in list) {
						var x = TiledJson.required(chunk, "x"),
							y = TiledJson.required(chunk, "y");
						var w = TiledJson.required(chunk, "width"),
							h = TiledJson.required(chunk, "height");
						if (w < 0 || h < 0)
							throw 'a chunk\'s size is negative';
						left = x < left ? x : left;
						upper = y < upper ? y : upper;
						right = x + w > right ? x + w : right;
						bottom = y + h > bottom ? y + h : bottom;
					}
					if (list.length > 0) {
						first = left;
						top = upper;
						columns = right - left;
						rows = bottom - upper;
					}
					for (_ in 0...columns * rows)
						read.push(0);
					for (chunk in list) {
						var x = TiledJson.whole(chunk, "x"),
							y = TiledJson.whole(chunk, "y");
						var w = TiledJson.whole(chunk, "width"),
							h = TiledJson.whole(chunk, "height");
						var ids = TiledJson.cells(TiledJson.field(chunk, "data"), encoding, compression, w * h, 'the chunk at $x, $y');
						for (row in 0...h)
							for (column in 0...w)
								read[(y - top + row) * columns + x - first + column] = ids[row * w + column];
					}
				}
			}
			firstColumn = first;
			firstRow = top;
			columnCount = columns;
			rowCount = rows;
			cells = read;
			drawOrder = TiledJson.text(json, "draworder", "topdown");
			objects = kind == Objects ? [
				for (i => o in TiledJson.list(json, "objects"))
					try new TiledObject(o, directory) catch (e:String) throw 'object $i: $e'
			] : [];
			var image = TiledJson.text(json, "image");
			imagePath = kind == Image && image != "" ? TiledJson.resolve(directory, image) : "";
			imageWidth = TiledJson.whole(json, "imagewidth");
			imageHeight = TiledJson.whole(json, "imageheight");
			repeatX = TiledJson.flag(json, "repeatx", false);
			repeatY = TiledJson.flag(json, "repeaty", false);
			transparentColor = TiledJson.color(json, "transparentcolor", 0);
			layers = kind == Group ? [for (l in TiledJson.list(json, "layers")) new TiledLayer(l, directory)] : [];
		} catch (e:String) {
			throw 'layer $name: $e';
		}
	}

	/** Returns a tile layer's cell: its global tile id, its flip bits included.

		@param column  The cell's column.
		@param row  The cell's row.
		@return  The global id, or 0 for an empty cell, a place outside the layer, or a layer of another kind. */
	public function getCell(column:Int, row:Int):Int {
		var c = column - firstColumn, r = row - firstRow;
		return c >= 0 && r >= 0 && c < columnCount && r < rowCount ? cells[r * columnCount + c] : 0;
	}
}
