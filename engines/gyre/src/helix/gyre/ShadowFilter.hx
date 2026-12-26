package helix.gyre;

/** Specifies how soft the edges of the shadows are (`GraphicsSettings.shadowFilter`). */
enum ShadowFilter {
	/** The edges are as sharp as the shadow map, and its texels are visible when it is small. The fastest. */
	Hard;

	/** The edges are blended over about 3 texels of the shadow map. */
	Soft;

	/** The edges are blended over about 5 texels of the shadow map. The slowest. */
	Softer;
}
