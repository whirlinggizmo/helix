package helix.gyre;

/** Specifies how a change of scene is displayed. */
enum SceneTransition {
	/** The next scene is displayed at once. */
	Cut;

	/** The view is faded to a color and back.

		@param seconds  The length of the whole transition: half fading out, half fading in.
		@param color  The color faded through, `0xAARRGGBB`. */
	Fade(seconds:Float, color:Int);
}
