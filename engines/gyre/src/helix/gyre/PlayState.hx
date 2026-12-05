package helix.gyre;

/** Specifies where something that plays over time is: an animation layer, a particle emitter. */
enum PlayState {
	/** It hasn't started, or it was stopped. */
	Stopped;

	/** It is playing. */
	Playing;

	/** It was paused where it is, by its own `pause`. The game's suspension doesn't change the state. */
	Paused;

	/** It reached its end and isn't looping. */
	Complete;
}
