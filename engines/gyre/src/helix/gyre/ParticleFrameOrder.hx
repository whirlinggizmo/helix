package helix.gyre;

/** Which of its texture's pictures a particle has (`ParticleEmitter3d.frameOrder`). */
enum ParticleFrameOrder {
	/** Each particle plays every picture of the range once, in order, evenly over its lifetime. */
	OverLifetime;

	/** Each particle has one picture of the range, drawn at random as it is emitted, its whole life. */
	Random;
}
