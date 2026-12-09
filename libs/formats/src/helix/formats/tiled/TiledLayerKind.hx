package helix.formats.tiled;

/** Specifies what a Tiled layer contains. */
enum TiledLayerKind {
	/** A grid of cells, each a global tile id (`TiledLayer.cells`): Tiled's `tilelayer`. */
	Tiles;

	/** Objects placed freely (`TiledLayer.objects`): Tiled's `objectgroup`. */
	Objects;

	/** One image (`TiledLayer.imagePath`): Tiled's `imagelayer`. */
	Image;

	/** Other layers (`TiledLayer.layers`): Tiled's `group`. */
	Group;
}
