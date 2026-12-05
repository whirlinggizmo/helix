package helix.gyre;

/** Represents one clip playing on a rig's skeleton, or a part of it, blended from the clip before it.

	A layer is played, paused and stopped as every other thing that plays over time, and is stopped where it is while the game is suspended, unless its rig isn't suspendable. A layer
	stopped by the game's suspension still reads `Playing`. */
extern class AnimationLayer3D {
	/** Gets the name of the bone the layer starts at, or null for `Rig3D.base`, which poses every bone. */
	var bone(default, null):String;

	/** Gets the name of the clip playing, or null when it is stopped. */
	var clipName(default, null):String;

	/** Gets where the layer is. */
	var state(default, null):PlayState;

	/** Gets or sets the time in the clip, in seconds, from 0 to the clip's length, clamped. */
	var time:Float;

	/** Gets or sets how fast the clip plays, 1 by default. 0 stops it where it is; a negative speed is clamped to 0. */
	var speed:Float;

	/** Gets or sets how much the layer counts over the layers before it, from 0 to 1, clamped. 1 by default. */
	var weight:Float;

	/** Gets or sets the function called when a clip that doesn't loop reaches its end, with the clip's name, or null. Null by
		default. */
	var onComplete:String->Void;

	/** Plays a clip from its start, blending from the pose before it.

		@param clipName  The clip's name, as `Rig3D.clipNames` lists it.
		@param blendSeconds  Optional. How long the pose before it is blended out, 0.2 by default.
		@param loop  Optional. Whether the clip loops, true by default.
		@return  False when the rig doesn't have the clip; the layer is unchanged then. */
	function play(clipName:String, blendSeconds:Float = 0.2, loop:Bool = true):Bool;

	/** Pauses the clip where it is. */
	function pause():Void;

	/** Continues a paused clip. */
	function resume():Void;

	/** Stops the clip, blending the layer out so the layers before it are seen again.

		@param blendSeconds  Optional. How long the layer is blended out, 0.2 by default. */
	function stop(blendSeconds:Float = 0.2):Void;
}
