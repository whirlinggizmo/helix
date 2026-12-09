package helix.formats.tiled;

import haxe.ds.ReadOnlyArray;

/** Represents an object of a Tiled object layer, or of a tile's collision shapes: its shape, place, size, rotation and properties, in
	the map's pixels.

	What an object stands for is the application's own: a spawn point, a trigger area, a path, a tile placed freely, read from its name,
	`className` and `properties`. `x` and `y` are in the pixels of the layer's or the tile's own units, without the layer's offset, and the
	shape is turned by `rotation` about them. */
class TiledObject {
	/** Gets the object's id, unique in its map; 0 when the file doesn't write one. */
	public final id:Int;

	/** Gets the object's name: empty when it doesn't have one. */
	public final name:String;

	/** Gets the object's class (Tiled's `class`, or its `type` before Tiled 1.9): empty when it doesn't have one. */
	public final className:String;

	/** Gets the object's shape. */
	public final kind:TiledObjectKind;

	/** Gets the object's x, in pixels: a point's, a polygon's origin, or a rectangle's left edge. */
	public final x:Float;

	/** Gets the object's y, in pixels, growing downward: a point's, a polygon's origin, or a rectangle's top edge (a tile's bottom edge in
		an orthogonal map). */
	public final y:Float;

	/** Gets the object's width, in pixels: 0 for a point, a polygon and a polyline. */
	public final width:Float;

	/** Gets the object's height, in pixels: 0 for a point, a polygon and a polyline. */
	public final height:Float;

	/** Gets the object's rotation about `x` and `y`, in radians, clockwise on the screen. */
	public final rotation:Float;

	/** Gets a value indicating whether the object is shown. */
	public final visible:Bool;

	/** Gets a tile object's global tile id, its flip bits included (`TiledMap.ID_MASK`); 0 for another shape. */
	public final globalId:Int;

	/** Gets a polygon's or a polyline's points relative to `x` and `y`, x and y for each, in pixels; empty for another shape. */
	public final points:ReadOnlyArray<Float>;

	/** Gets the path of the template the object is an instance of (a `.tj` or `.tx` file), resolved against the directory of the file
		the object is in; empty when it isn't one.

		_Note that a template's fields aren't merged into the object: the object's fields are those its own file writes._ */
	public final templatePath:String;

	/** Gets the object's custom properties. */
	public final properties:TiledProperties;

	/** Gets a text object's text: empty for another shape. */
	public final text:String;

	/** Gets a text object's font family; "sans-serif" by default. */
	public final fontFamily:String;

	/** Gets a text object's font size, in pixels; 16 by default. */
	public final pixelSize:Int;

	/** Gets a value indicating whether a text object's lines wrap at its width. */
	public final wrap:Bool;

	/** Gets a text object's color, 0xAARRGGBB; opaque black by default. */
	public final color:Int;

	/** Gets a value indicating whether a text object's font is bold. */
	public final bold:Bool;

	/** Gets a value indicating whether a text object's font is italic. */
	public final italic:Bool;

	/** Gets a value indicating whether a text object is underlined. */
	public final underline:Bool;

	/** Gets a value indicating whether a text object is struck out. */
	public final strikeOut:Bool;

	/** Gets a value indicating whether a text object's glyphs are kerned; true by default. */
	public final kerning:Bool;

	/** Gets a text object's alignment across its width, as Tiled writes it: `left`, `center`, `right` or `justify`. */
	public final horizontalAlignment:String;

	/** Gets a text object's alignment down its height, as Tiled writes it: `top`, `center` or `bottom`. */
	public final verticalAlignment:String;

	// Reads an object's JSON, the paths it names resolved against a directory.

	@:allow(helix.formats.tiled)
	function new(json:Dynamic, directory:String) {
		if (!TiledJson.isRecord(json))
			throw 'an object isn\'t a JSON object';
		id = TiledJson.whole(json, "id");
		name = TiledJson.text(json, "name");
		var classText = TiledJson.text(json, "class");
		className = classText != "" ? classText : TiledJson.text(json, "type");
		x = TiledJson.number(json, "x");
		y = TiledJson.number(json, "y");
		rotation = TiledJson.number(json, "rotation") * Math.PI / 180;
		visible = TiledJson.flag(json, "visible", true);
		var template = TiledJson.text(json, "template");
		templatePath = template == "" ? "" : TiledJson.resolve(directory, template);
		properties = TiledProperties.read(json, directory);
		var gid:Dynamic = TiledJson.field(json, "gid");
		var polygon:Dynamic = TiledJson.field(json, "polygon"),
			polyline:Dynamic = TiledJson.field(json, "polyline");
		var textJson:Dynamic = TiledJson.field(json, "text");
		var shape:TiledObjectKind = Rectangle;
		var corners:Array<Float> = [];
		globalId = 0;
		if (gid != null) {
			shape = Tile;
			globalId = TiledJson.globalId(gid, "gid");
		} else if (TiledJson.flag(json, "point", false))
			shape = Point;
		else if (TiledJson.flag(json, "ellipse", false))
			shape = Ellipse;
		else if (polygon != null || polyline != null) {
			shape = polygon != null ? Polygon : Polyline;
			for (p in TiledJson.list(json, polygon != null ? "polygon" : "polyline")) {
				corners.push(TiledJson.number(p, "x"));
				corners.push(TiledJson.number(p, "y"));
			}
		} else if (textJson != null) {
			if (!TiledJson.isRecord(textJson))
				throw 'object $id\'s "text" isn\'t an object';
			shape = Text;
		}
		kind = shape;
		points = corners;
		var sized = shape != Point && shape != Polygon && shape != Polyline;
		width = sized ? TiledJson.number(json, "width") : 0;
		height = sized ? TiledJson.number(json, "height") : 0;
		text = TiledJson.text(textJson, "text");
		fontFamily = TiledJson.text(textJson, "fontfamily", "sans-serif");
		pixelSize = TiledJson.whole(textJson, "pixelsize", 16);
		wrap = TiledJson.flag(textJson, "wrap", false);
		color = TiledJson.color(textJson, "color", 0xff000000);
		bold = TiledJson.flag(textJson, "bold", false);
		italic = TiledJson.flag(textJson, "italic", false);
		underline = TiledJson.flag(textJson, "underline", false);
		strikeOut = TiledJson.flag(textJson, "strikeout", false);
		kerning = TiledJson.flag(textJson, "kerning", true);
		horizontalAlignment = TiledJson.text(textJson, "halign", "left");
		verticalAlignment = TiledJson.text(textJson, "valign", "top");
	}
}
