package helix.gyre;

/** Represents one animation playing on a model's skeleton, or on a part of it, blended from the animation before it.

	A layer is played, paused, resumed and stopped in the same way as everything else that plays over time. A layer follows its model's
	`Node3d.processMode`: while the scene is paused, the layer of a pausable model is stopped where it is, and its state is still
	`Playing`. */
extern class AnimationLayer3d {
	/** Gets the name of the bone the layer starts at, or null for a layer that poses every bone, such as `Model3d.base`. It is
		changed by `setBone`. */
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

	/** Changes the bones the layer poses while its animation plays on where it is, so an attack moves from the whole body to the
		upper body when the character starts to move. The bones it gains or loses are blended in or out.

		@param bone  The name of the bone the layer starts at, or null for every bone.
		@param blendSeconds  Optional. The seconds over which the change is blended. 0.2 by default.
		@return  False when the skeleton doesn't contain the bone. In that case the layer is unchanged. */
	function setBone(bone:String, blendSeconds:Float = 0.2):Bool;

	/** Pauses the animation where it is. */
	function pause():Void;

	/** Continues a paused animation. */
	function resume():Void;

	/** Stops the animation. The layer is blended out, so that only the layers before it are applied.

		@param blendSeconds  Optional. The seconds over which the layer is blended out. 0.2 by default. */
	function stop(blendSeconds:Float = 0.2):Void;
}
