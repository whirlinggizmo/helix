package helix.gyre;

import helix.geometry.Animation3d;

/** Represents the animations a model may play (`Model3d.animations`): those of its data, then those added. Its animator plays them by
	name (`Model3d.animator`). */
@:access(helix.gyre.Model3d)
@:access(helix.gyre.Node)
class AnimationLibrary {
	/** Gets the names of the animations, as the data has them: those of the model's data, then those added. The array is the library's
		own. It is changed only by the model's `modelHandle` and by `addAnimations`. */
	public var animationNames(get, never):Array<String>;

	/** Returns the animation of a name. When the library doesn't contain that name, it returns the one whose name ends in `|` and that
		name (Blender's `CharacterArmature|Run` is found as `Run`), as long as only one animation's name ends that way. An animator
		locates an animation the same way (`AnimationLayer3d.play`).

		@param name  The name.
		@return  The animation, or null when there isn't one or the model's data isn't ready. */
	public function findAnimation(name:String):Null<Animation3d> {
		if (model.refused("findAnimation"))
			return null;
		var skeleton = model.useSkeleton();
		skeleton.refresh();
		return skeleton.findAnimation(name);
	}

	/** Adds an asset's animations to those the model may play. An animation added earlier under the same name is replaced. They are
		added once the resource is ready, and added again when it is replaced.

		@param animationHandle  The animations' handle, from `Resources.loadAnimationData`. Their bones' names are matched to the
			model's. */
	public function addAnimations(animationHandle:ResourceHandle<AnimationData>):Void {
		if (!model.refused("addAnimations"))
			model.useSkeleton().addAnimations(animationHandle);
	}

	// The model whose animations these are.
	final model:Model3d;

	@:allow(helix.gyre)
	function new(model:Model3d)
		this.model = model;

	function get_animationNames():Array<String> {
		var skeleton = model.useSkeleton();
		skeleton.refresh();
		return skeleton.animationNames;
	}
}
