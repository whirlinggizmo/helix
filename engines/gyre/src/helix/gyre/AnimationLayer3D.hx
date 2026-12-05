package helix.gyre;

/** Represents one clip playing on a rig's skeleton, or on a part of it, blended from the clip before it.

	A layer is played, paused and stopped as every other thing that plays over time. It is stopped where it is while the application
	is suspended, unless its rig isn't suspendable. Its state still reads `Playing` then. */
extern class AnimationLayer3D {
	/** Gets the name of the bone the layer starts at, or null for `Rig3D.base`, by which every bone is posed. */
	var bone(default, null):String;

	/** Gets the name of the clip playing, or null when the layer is stopped. */
	var clipName(default, null):String;

	/** Gets the layer's state. */
	var state(default, null):PlayState;

	/** Gets or sets the time in the clip, in seconds, from 0 to the clip's length, clamped. */
	var time:Float;

	/** Gets or sets how fast the clip plays. 1 by default. At 0 the clip is stopped where it is. A negative speed is clamped to 0. */
	var speed:Float;

	/** Gets or sets how much the layer counts over the layers before it, from 0 to 1, clamped. 1 by default. */
	var weight:Float;

	/** Gets or sets the function called with the clip's name when a clip that doesn't loop reaches its end, or null. Null by
		default. */
	var onComplete:String->Void;

	/** Plays a clip from its start, blended from the pose before it.

		@param clipName  The clip's name, as listed by `Rig3D.clipNames`.
		@param blendSeconds  Optional. The seconds over which the pose before it is blended out. 0.2 by default.
		@param loop  Optional. Whether the clip loops. True by default.
		@return  False when the rig doesn't contain the clip. The layer is unchanged then. */
	function play(clipName:String, blendSeconds:Float = 0.2, loop:Bool = true):Bool;

	/** Pauses the clip where it is. */
	function pause():Void;

	/** Continues a paused clip. */
	function resume():Void;

	/** Stops the clip. The layer is blended out, so that the layers before it are drawn alone again.

		@param blendSeconds  Optional. The seconds over which the layer is blended out. 0.2 by default. */
	function stop(blendSeconds:Float = 0.2):Void;
}
