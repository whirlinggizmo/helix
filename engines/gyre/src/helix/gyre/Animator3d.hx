package helix.gyre;

import helix.math.Quaternion;

/** Plays a model's animations on its animation layers and poses its skeleton from them (`Model3d.animator`). `base` poses every bone,
	and each animation layer created after it poses a bone and the bones under it, over those before it. */
@:access(helix.gyre.Model3d)
@:access(helix.gyre.Node)
class Animator3d {
	/** Gets the animation layer posing the whole skeleton, or null when the model doesn't have a skeleton or its data isn't ready. */
	public var base(get, never):AnimationLayer3d;

	/** Gets the animation layers created by `createAnimationLayer`, in the order they are applied, after `base`. The array is the
		animator's own. It is changed only through `createAnimationLayer`. */
	public var animationLayers(get, never):Array<AnimationLayer3d>;

	/** Plays an animation on `base`, as `AnimationLayer3d.play` plays it.

		@param animationName  The animation's name (`AnimationLibrary.findAnimation`).
		@param blendSeconds  Optional. The seconds over which the pose before blends into the animation: 0.2 by default.
		@param loop  Optional. Whether the animation loops: true by default.
		@return  False when the animation isn't found, or the model doesn't have a skeleton or its data isn't ready. */
	public function play(animationName:String, blendSeconds:Float = 0.2, loop:Bool = true):Bool {
		var layer = base;
		return layer != null && layer.play(animationName, blendSeconds, loop);
	}

	/** Creates an animation layer posing one bone and the bones under it, or every bone, over the animation layers before it. With
		an animation layer created for "Abdomen", an attack is played on the upper body while the legs are posed by `base`.

		@param bone  Optional. The name of the bone the animation layer starts at, or null for every bone. Null by default.
		@return  The animation layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone or the model's data isn't ready. */
	public function createAnimationLayer(?bone:String):AnimationLayer3d {
		return model.refused("createAnimationLayer") ? null : model.useSkeleton().createAnimationLayer(bone);
	}

	/** Turns a bone, and the bones under it, over the pose of the animation layers, such as a spine toward an aim. The turn stays until it
		is set again, and is applied to each new pose, so it doesn't add up from frame to frame. Several bones' turns add up down the skeleton.

		@param bone  The bone's name.
		@param rotation  The turn, copied, about the model's own axes rather than the bone's, or null to remove it.
		@return  False when the skeleton doesn't contain the bone or the model's data isn't ready. */
	public function setBoneTurn(bone:String, rotation:Null<Quaternion>):Bool {
		return model.refused("setBoneTurn") ? false : model.useSkeleton().setBoneTurn(bone, rotation);
	}

	/** Gets or sets a value indicating whether the model's animations advance and pose it in each fixed step, before the bodies move
		that step, rather than once a frame after `Scene.update`. False by default.

		Set it for a model whose bones are followed by colliders (`Model3d.createBoneColliders`, `Model3d.createBoneNode`), so the bodies
		meet them where the pose is in that step, and the result doesn't depend on the frame rate. At several steps a frame it is posed at
		each; at a frame without a step it isn't posed. It is drawn between its last two steps' poses, each bone's place blended, as a node
		moved in the fixed steps is. The nodes following its bones are placed at each step, and drawn between their last two steps too.
		`Model3d.computeBoneWorld` returns the last step's place in `fixedUpdate` and `update`. While the scene is paused it advances only
		when its mode is `Always`, on the real clock's steps, as a body does. A model bound to another's skeleton (`Model3d.bindSkeleton`)
		follows that one's pose. */
	public var posesInSteps(default, set):Bool = false;

	// The model this animator poses.
	final model:Model3d;

	@:allow(helix.gyre)
	function new(model:Model3d)
		this.model = model;

	function get_base():AnimationLayer3d
		return model.refused("base") ? null : model.useSkeleton().base();

	function get_animationLayers():Array<AnimationLayer3d> {
		var skeleton = model.useSkeleton();
		skeleton.refresh();
		return skeleton.layers;
	}

	function set_posesInSteps(value:Bool):Bool {
		if (model.refused("posesInSteps"))
			return posesInSteps;
		if (value)
			helix.gyre.collision.PosedSteps.take(model);
		else
			helix.gyre.collision.PosedSteps.release(model);
		return posesInSteps = value;
	}
}
