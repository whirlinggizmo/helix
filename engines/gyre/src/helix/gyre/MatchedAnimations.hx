package helix.gyre;

import helix.geometry.Animation3d;
import helix.geometry.Skeleton3d;

/** The animations of an asset (`AnimationData`) matched to a skeleton's bones by name, and each one's sampler: shared by every model of the
	skeleton they are added to, so a crowd of one skeleton matches them once. */
@:noCompletion
@:allow(helix.gyre)
class MatchedAnimations {
	final data:AnimationData;
	final skeleton:Skeleton3d;
	final animations:Array<Animation3d>;
	// Each animation's sampler, null until its first sample.
	final samplers:Array<Null<AnimationSampler3d>>;
	// How many models they are added to.
	var useCount = 0;

	function new(data:AnimationData, skeleton:Skeleton3d, animations:Array<Animation3d>) {
		this.data = data;
		this.skeleton = skeleton;
		this.animations = animations;
		samplers = [for (_ in animations) null];
	}

	// A model's use of them ended: its data forgets them after the last one's.
	function endUse():Void
		if (--useCount == 0)
			data.matched.remove(this);
}
