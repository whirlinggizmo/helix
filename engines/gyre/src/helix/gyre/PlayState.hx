package helix.gyre;

/** Specifies the state of something that plays over time: an animation layer, a particle emitter, an audio player. */
enum PlayState {
	/** It hasn't been started, or it was stopped. */
	Stopped;

	/** It is playing. */
	Playing;

	/** It was paused by its own `pause`, and remains where it was. The scene's pause doesn't change the state, and it remains `Paused`
		after the scene's pause ends. */
	Paused;

	/** Its end was reached and it isn't looping. */
	Complete;
}
