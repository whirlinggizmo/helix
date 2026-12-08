package helix.gyre;

import helix.geometry.Animation3d;

/** Represents the animations of a glTF asset, requested from `Resources.loadAnimationData`. A model plays them by name once they
	are added to it (`Model3d.addAnimations`). */
class AnimationData {
	/** Gets the animations, in the asset's order. The array is the resource's own. */
	public var animations(default, null):Array<Animation3d>;

	// The names of the bones of the asset's skeleton, by index, which the animations' tracks name by index: a model playing them
	// matches its bones to theirs by name. Empty for an asset without a skeleton.
	@:allow(helix.gyre)
	final boneNames:Array<String>;

	@:allow(helix.gyre)
	function new(animations:Array<Animation3d>, boneNames:Array<String>) {
		this.animations = animations;
		this.boneNames = boneNames;
	}
}
