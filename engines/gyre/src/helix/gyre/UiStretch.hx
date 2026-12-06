package helix.gyre;

/** Specifies which of a UI node's sizes follow its parent's (`UiNode.stretch`). */
enum UiStretch {
	/** The node's width and height are its own. */
	None;

	/** The width spans the parent's, less `x` on each side. */
	Width;

	/** The height spans the parent's, less `y` on each side. */
	Height;

	/** Both, as `Width` and `Height` do. */
	Both;
}
