package helix.gyre;

import helix.geometry.Animation3d;

/** Represents the animations of a glTF asset, requested from `Resources.loadAnimationData`. A model plays them by name once they
	are added to it (`Model3d.addAnimations`). */
class AnimationData {
	/** Gets the animations, in the asset's order. The array is the resource's own. */
	public var animations(default, null):Array<Animation3d>;

	@:allow(helix.gyre)
	function new(animations:Array<Animation3d>) {
		this.animations = animations;
	}
}
