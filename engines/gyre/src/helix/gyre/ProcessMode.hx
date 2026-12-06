package helix.gyre;

/** Specifies whether a node or an audio player runs while its scene is paused (`Scene.paused`). */
enum ProcessMode {
	/** It runs as its parent does. A node at the top of a tree, such as a scene's `root`, and an audio player run as `Pausable`. */
	Inherit;

	/** It stops while the scene is paused, where it is, and continues from there once the pause ends. */
	Pausable;

	/** It runs whether the scene is paused or not, such as a pause menu's 3D preview or its music. */
	Always;
}
