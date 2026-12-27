package helix.gyre.renderer;

import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.BlendOperation;

/** How the 3D layers' draws are blended into the picture. An image's alpha is 1, less how far past white an opaque surface's light is
	while its layer has a bloom (output.glsl), so each blend leaves it as the bloom reads it: `Blend.OPAQUE` replaces it, and `Blend.ALPHA`
	covers it by the draw's alpha. On the screen the alpha stays 1. */
@:noCompletion
@:allow(helix.gyre)
class SurfaceBlend {
	/** A draw added, its color multiplied by its alpha. The picture's alpha is retained. */
	static inline final ADDED:Blend = new Blend(BlendFactor.SourceAlpha, BlendFactor.One, BlendOperation.Add, BlendFactor.Zero, BlendFactor.One);

	/** A surface added, its color multiplied in its shader. Its alpha, how far past white it is, is subtracted from the picture's. */
	static inline final GLOWING:Blend = new Blend(BlendFactor.One, BlendFactor.One, BlendOperation.Add, BlendFactor.One, BlendFactor.One,
		BlendOperation.ReverseSubtract);
}
