package helix.gyre;

/** Specifies how light brighter than white is drawn on a lit surface, after the layer's exposure (`SceneLayer3d.toneMapping`). */
enum ToneMapping {
	/** Khronos PBR Neutral: a color is drawn as it is up to near white, and brighter light rolls off toward white. A lit color is drawn a
		little darker, by 0.04 at most in linear light. */
	Neutral;

	/** Without a tone mapping: each channel is cut at white. */
	None;
}
