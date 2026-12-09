package helix.formats.tiled;

/** Specifies the shape of a Tiled object, as Tiled's tools place it. */
enum TiledObjectKind {
	/** A rectangle, `x` and `y` its top left corner before its rotation. */
	Rectangle;

	/** An ellipse within the rectangle at `x` and `y` of `width` by `height`. */
	Ellipse;

	/** A point at `x` and `y`, without a size. */
	Point;

	/** A closed polygon through `points`, relative to `x` and `y`. */
	Polygon;

	/** An open line through `points`, relative to `x` and `y`. */
	Polyline;

	/** A text in the rectangle at `x` and `y` of `width` by `height` (`TiledObject.text`). */
	Text;

	/** A tile (`TiledObject.globalId`) drawn in the rectangle of `width` by `height`, placed by its tileset's object alignment: in an
		orthogonal map, `x` and `y` are its bottom left corner. */
	Tile;
}
