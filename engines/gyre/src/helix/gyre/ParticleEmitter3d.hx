package helix.gyre;

/** Represents many small particles moved by the engine: sparks, dust, smoke.

	One emitter is created for a kind of effect and burst wherever the effect happens, so 50 death bursts are one emitter and one
	draw. Particles are moved in the world, not with the emitter. An emitter follows its `Node3d.processMode`: while the scene is
	paused, a pausable emitter and its particles are stopped where they are, and its state is unchanged. */
extern class ParticleEmitter3d extends Node3d {
	/** Creates an emitter, `Playing`. By default, 20 white particles are emitted a second. Each lasts a second and starts upward at 1 to 2
		world units a second.

		@param capacity  The maximum count of particles alive at once. The oldest particle is replaced by one emitted past the
			capacity. */
	function new(capacity:Int);

	/** Gets the maximum count of particles alive at once. */
	var capacity(default, null):Int;

	/** Gets the count of particles alive. */
	var particleCount(default, null):Int;

	/** Gets the emitter's state. It is `Playing` once created, and while particles are emitted at `rate`. A burst is emitted in
		every state. */
	var state(default, null):PlayState;

	/** Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default. At 0, particles are
		emitted by `burst` alone. */
	var rate:Float;

	/** Gets or sets how long a particle lasts, in seconds. 1 by default. */
	var lifetime:Float;

	/** Gets or sets the minimum speed a particle starts at, in world units a second. 1 by default. */
	var minSpeed:Float;

	/** Gets or sets the maximum speed a particle starts at, in world units a second. 2 by default. */
	var maxSpeed:Float;

	/** Gets or sets the width of the cone that particles start in, in radians around the emitter's up direction, from 0 to π,
		clamped. π/4 by default. At π, particles are emitted in every direction. */
	var spread:Float;

	/** Gets or sets the acceleration on y, in world units a second squared. 0 by default. At -9.8, particles fall as they would on
		Earth, where a world unit is a meter. */
	var gravity:Float;

	/** Gets or sets a particle's size, in world units. 0.1 by default. */
	var size:Float;

	/** Gets or sets a particle's color when emitted, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets a particle's color at the end of its life, `0xAARRGGBB`. A particle's color is blended toward it over the particle's
		lifetime. A
		transparent white by default, so particles fade out. */
	var endColor:Int;

	/** Gets or sets how particles are combined with what's behind them. `Add` by default, so that crossing particles glow. */
	var blend:BlendMode;

	/** Emits particles at once, at a point in the world, in every state. An emitter of bursts alone has a `rate` of 0.

		@param count  The count of particles to emit.
		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param color  Optional. The particles' color, `0xAARRGGBB`, used in place of `color` for this burst. */
	function burst(count:Int, x:Float, y:Float, z:Float, ?color:Int):Void;

	/** Starts emitting at `rate`. */
	function play():Void;

	/** Pauses the particles where they are. */
	function pause():Void;

	/** Continues a paused emitter. */
	function resume():Void;

	/** Stops emitting and removes the particles alive. */
	function stop():Void;
}
