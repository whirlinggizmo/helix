package helix.formats.tiled;

import haxe.ds.ReadOnlyArray;

/** Represents a tile a Tiled tileset lists: one with a class, custom properties, an animation, collision shapes or an image of its own.

	A tileset lists only those tiles (`TiledTileset.tiles`); a tile of a tileset's image without any of them isn't listed. A tile of
	a tileset of separate images (a collection of images) is always listed, with its image. */
class TiledTile {
	/** Gets the tile's id in its tileset: its global id less the tileset's `firstGlobalId`. */
	public final id:Int;

	/** Gets the tile's class (Tiled's `class`, or its `type` before Tiled 1.9): empty when it doesn't have one. */
	public final className:String;

	/** Gets the tile's probability of being chosen by Tiled's terrain and random brushes, 1 by default. */
	public final probability:Float;

	/** Gets the tile's custom properties. */
	public final properties:TiledProperties;

	/** Gets the tile's animation, its frames in order: empty when it isn't animated. */
	public final frames:ReadOnlyArray<TiledFrame>;

	/** Gets the tile's collision shapes, in the tile's pixels from its top left corner: empty when it doesn't have any. */
	public final objects:ReadOnlyArray<TiledObject>;

	/** Gets the path of the tile's own image, resolved against the tileset's directory: empty for a tile of the tileset's image. */
	public final imagePath:String;

	/** Gets the width of the tile's own image, in pixels: 0 for a tile of the tileset's image. */
	public final imageWidth:Int;

	/** Gets the height of the tile's own image, in pixels: 0 for a tile of the tileset's image. */
	public final imageHeight:Int;

	/** Gets the left edge of the tile's rectangle in its image, in pixels: its place in the tileset's image, or in its own image. */
	public final x:Int;

	/** Gets the top edge of the tile's rectangle in its image, in pixels. */
	public final y:Int;

	/** Gets the width of the tile's rectangle in its image, in pixels. */
	public final width:Int;

	/** Gets the height of the tile's rectangle in its image, in pixels. */
	public final height:Int;

	// Reads a tile's JSON in a tileset, the paths it names resolved against a directory, and its rectangle in the tileset's image when the
	// tileset has one (the tile without an image of its own).

	@:allow(helix.formats.tiled)
	function new(json:Dynamic, directory:String, tileset:TiledTileset) {
		if (!TiledJson.isRecord(json))
			throw 'a tile isn\'t a JSON object';
		id = TiledJson.required(json, "id");
		if (id < 0)
			throw 'tile $id\'s id is negative';
		var classText = TiledJson.text(json, "class");
		className = classText != "" ? classText : TiledJson.text(json, "type");
		probability = TiledJson.number(json, "probability", 1);
		properties = TiledProperties.read(json, directory);
		frames = [
			for (frame in TiledJson.list(json, "animation"))
				new TiledFrame(TiledJson.required(frame, "tileid"), TiledJson.number(frame, "duration") / 1000)
		];
		var group:Dynamic = TiledJson.field(json, "objectgroup");
		objects = group == null ? [] : [for (o in TiledJson.list(group, "objects")) new TiledObject(o, directory)];
		var image = TiledJson.text(json, "image");
		imagePath = image == "" ? "" : TiledJson.resolve(directory, image);
		imageWidth = TiledJson.whole(json, "imagewidth");
		imageHeight = TiledJson.whole(json, "imageheight");
		if (image != "") {
			x = TiledJson.whole(json, "x");
			y = TiledJson.whole(json, "y");
			width = TiledJson.whole(json, "width", imageWidth);
			height = TiledJson.whole(json, "height", imageHeight);
		} else {
			x = tileset.getTileX(id);
			y = tileset.getTileY(id);
			width = tileset.tileWidth;
			height = tileset.tileHeight;
		}
	}
}
