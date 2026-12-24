package helix.gyre;

import helix.geometry.Animation3d;

/** Represents the animations of a glTF asset, requested from `Resources.loadAnimationData`. A model plays them by name once they
	are added to it (`AnimationLibrary.addAnimations`). */
class AnimationData {
	/** Gets the animations, in the asset's order. The array is the resource's own. */
	public var animations(default, null):Array<Animation3d>;

	// The names of the bones of the asset's skeleton, by index, which the animations' tracks name by index: a model playing them
	// matches its bones to theirs by name. Empty for an asset without a skeleton.
	@:allow(helix.gyre)
	final boneNames:Array<String>;

	// The animations matched to each skeleton whose models they are added to.
	@:allow(helix.gyre)
	final matched:Array<MatchedAnimations> = [];

	/** Returns the animation of a name. When the animations don't contain that name, it returns the one whose name ends in `|` and that name
		(Blender's `CharacterArmature|Run` is found as `Run`), as long as only one animation's name ends that way. A model locates an
		animation the same way (`AnimationLayer3d.play`).

		@param name  The name.
		@return  The animation, or null when there isn't one. */
	public function findAnimation(name:String):Null<Animation3d>
		return ModelSkeleton.locate(animations, name);

	@:allow(helix.gyre)
	function new(animations:Array<Animation3d>, boneNames:Array<String>) {
		this.animations = animations;
		this.boneNames = boneNames;
	}
}
