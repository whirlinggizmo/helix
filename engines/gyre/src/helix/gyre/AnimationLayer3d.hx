package helix.gyre;

/** Represents one animation playing on a model's skeleton, or on a part of it, blended from the animation before it.

	A layer is played, paused, resumed and stopped in the same way as everything else that plays over time. It is stopped where it is
	while the application
	is suspended, unless its model isn't suspendable. Its state is still `Playing` while it is stopped that way. */
extern class AnimationLayer3d {
	/** Gets the name of the bone the layer starts at, or null for `Model3d.base`, the layer that poses every bone. */
	var bone(default, null):String;

	/** Gets the name of the animation playing, or null when the layer is stopped. */
	var animationName(default, null):String;

	/** Gets the layer's state. */
	var state(default, null):PlayState;

	/** Gets or sets the time in the animation, in seconds, from 0 to the animation's length, clamped. */
	var time:Float;

	/** Gets or sets how fast the animation plays. 1 by default. At 0 the animation is stopped where it is. A negative speed is clamped to 0. */
	var speed:Float;

	/** Gets or sets how strongly the layer's pose replaces the pose of the layers before it, from 0 to 1, clamped. 1 by default. */
	var weight:Float;

	/** Gets or sets the function called with the animation's name when an animation that doesn't loop reaches its end, or null. Null by
		default. */
	var onComplete:String->Void;

	/** Plays an animation from its start, blended from the pose before it.

		@param animationName  The animation's name, as listed by `Model3d.animationNames`.
		@param blendSeconds  Optional. The seconds over which the pose before it is blended out. 0.2 by default.
		@param loop  Optional. Whether the animation loops. True by default.
		@return  False when the model doesn't contain the animation. In that case the layer is unchanged. */
	function play(animationName:String, blendSeconds:Float = 0.2, loop:Bool = true):Bool;

	/** Pauses the animation where it is. */
	function pause():Void;

	/** Continues a paused animation. */
	function resume():Void;

	/** Stops the animation. The layer is blended out, so that only the layers before it are applied.

		@param blendSeconds  Optional. The seconds over which the layer is blended out. 0.2 by default. */
	function stop(blendSeconds:Float = 0.2):Void;
}
