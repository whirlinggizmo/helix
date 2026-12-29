package helix.services.models;

import helix.math.Transform3d;

/** Represents a node of a model's file (`ModelData.nodes`): its name, its parent, and where it is at rest. A node may have meshes, as a
	chest's lid, or mark a place alone, as a hinge or the socket for a sword in a hand. */
class ModelNode {
	/** Gets the name: empty when it doesn't have one. */
	public final name:String;

	/** Gets the index of its parent in `ModelData.nodes`, before it; -1 for a root. */
	public final parentIndex:Int;

	/** Gets the index of the bone it is in `ModelData.skeleton`; -1 for a node that isn't a bone. */
	public final boneIndex:Int;

	/** Gets where it is at rest, relative to its parent; for a root, relative to the model. */
	public final rest:Transform3d;

	@:allow(helix.services.models)
	function new(name:String, parentIndex:Int, boneIndex:Int, rest:Transform3d) {
		this.name = name;
		this.parentIndex = parentIndex;
		this.boneIndex = boneIndex;
		this.rest = rest;
	}
}
