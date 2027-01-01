package helix.gyre;

import helix.geometry.Skeleton3d;
import helix.log.Log;

/** The model that casts another's shadow (`Model3d.shadowModelHandle`), which isn't in the scene: the shadows' passes draw its meshes at the
	other's place, in the other's pose. Created by the first `shadowModelHandle` set, so an application without one doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class ShadowModel extends Model3d {
	// This model's skeleton and the other's, when this one's bones weren't all in the other's, so they aren't matched again each frame.
	var refusedSkeleton:Null<Skeleton3d> = null;
	var refusedOther:Null<Skeleton3d> = null;

	// This model, bound to the other's skeleton when both have one, or the other while this one's data isn't ready or doesn't fit its bones.
	override function casterFor(model:Model3d):Model3d {
		if (meshes.length == 0)
			return model;
		if (model.posing == null)
			return this;
		var followed:ModelSkeleton = cast model.posing, own = useSkeleton();
		followed.refresh();
		own.refresh();
		followed.caster = own;
		if (own.owner == followed || own.skeleton == null || followed.skeleton == null)
			return this;
		if (refusedSkeleton == own.skeleton && refusedOther == followed.skeleton)
			return model;
		if (own.bind(followed))
			return this;
		refusedSkeleton = own.skeleton;
		refusedOther = followed.skeleton;
		Log.warn("Model3d.shadowModelHandle: the model's own meshes cast its shadow, as its skeleton doesn't have every bone the shadow model's meshes follow",
			"gyre");
		return model;
	}
}
