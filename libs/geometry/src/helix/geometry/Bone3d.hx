package helix.geometry;

import helix.math.Transform3d;

/** Represents a bone of a skeleton: its name, its parent, and where it is at rest. */
class Bone3d {
	/** Gets its name: empty when it doesn't have one. */
	public final name:String;

	/** Gets the index of its parent in its skeleton's `bones`, before it; -1 for a root. */
	public final parentIndex:Int;

	/** Gets where it is at rest, relative to its parent; for a root, relative to the model, with whatever placed it there. */
	public final rest:Transform3d;

	/** Creates a bone.

		@param name  Its name.
		@param parentIndex  Its parent's index, before it; -1 for a root.
		@param rest  Where it is at rest. */
	public function new(name:String, parentIndex:Int, rest:Transform3d) {
		this.name = name;
		this.parentIndex = parentIndex;
		this.rest = rest;
	}
}
