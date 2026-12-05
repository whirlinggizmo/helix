package helix.gyre;

/** Specifies how a surface's color is combined with what's drawn behind it. */
enum BlendMode {
	/** What's behind the surface is covered. The surface's alpha is ignored. */
	Opaque;

	/** The surface is mixed with what's behind it by its alpha. */
	Alpha;

	/** The surface's color, scaled by its alpha, is added to what's behind it, so that crossing surfaces glow. */
	Add;
}
