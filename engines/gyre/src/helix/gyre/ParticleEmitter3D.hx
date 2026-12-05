package helix.gyre;

/** Represents many small particles moved by the engine: sparks, dust, smoke.

	A game creates one emitter for a kind of effect and bursts it where the effect happens, so 50 death bursts are one emitter and one
	draw. Particles move in the world, not with the emitter. A suspendable emitter is stopped where it is while the game is suspended. */
extern class ParticleEmitter3D extends Node3D {
	/** Creates an emitter that emits 20 white particles a second, each lasting a second, flying up at 1 to 2 meters a second.

		@param capacity  The most particles alive at once. A particle emitted past it replaces the oldest. */
	function new(capacity:Int);

	/** Gets the most particles alive at once. */
	var capacity(default, null):Int;

	/** Gets the particles alive. */
	var particleCount(default, null):Int;

	/** Gets where the emitter is. `Playing` while it emits at `rate`; a burst is emitted in every state but `Stopped`. */
	var state(default, null):PlayState;

	/** Gets or sets how many particles are emitted a second while playing, 0 or more, clamped. 20 by default; 0 emits by `burst`
		alone. */
	var rate:Float;

	/** Gets or sets how long a particle lasts, in seconds. 1 by default. */
	var lifetime:Float;

	/** Gets or sets the least speed a particle starts at, in meters a second. 1 by default. */
	var minSpeed:Float;

	/** Gets or sets the most speed a particle starts at, in meters a second. 2 by default. */
	var maxSpeed:Float;

	/** Gets or sets how wide the cone particles start in is, in radians around the emitter's up direction, from 0 to π, clamped. π/4 by
		default; π emits in every direction. */
	var spread:Float;

	/** Gets or sets the acceleration on y, in meters a second squared. 0 by default; -9.8 causes particles to fall. */
	var gravity:Float;

	/** Gets or sets a particle's size, in world units. 0.1 by default. */
	var size:Float;

	/** Gets or sets a particle's color when emitted, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets a particle's color at the end of its life, `0xAARRGGBB`, blended to over its lifetime. A transparent white by
		default, so particles fade out. */
	var endColor:Int;

	/** Gets or sets how particles are combined with what's behind them. `Add` by default, so they glow where they cross. */
	var blend:BlendMode;

	/** Emits particles at once, at a point in the world.

		@param count  How many to emit.
		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param color  Optional. The particles' color, `0xAARRGGBB`, in place of `color` for this burst. */
	function burst(count:Int, x:Float, y:Float, z:Float, ?color:Int):Void;

	/** Starts emitting at `rate`. */
	function play():Void;

	/** Pauses the particles where they are. */
	function pause():Void;

	/** Continues after `pause`. */
	function resume():Void;

	/** Stops emitting and removes the particles alive. */
	function stop():Void;
}
