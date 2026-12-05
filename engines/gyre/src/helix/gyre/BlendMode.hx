package helix.gyre;

/** Specifies how a surface's color is combined with what's drawn behind it. */
enum BlendMode {
	/** The surface covers what's behind it. Its alpha is ignored. */
	Opaque;

	/** The surface is mixed with what's behind it by its alpha. */
	Alpha;

	/** The surface's color, scaled by its alpha, is added to what's behind it, so crossing surfaces glow. */
	Add;
}
