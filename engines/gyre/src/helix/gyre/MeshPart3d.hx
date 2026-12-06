package helix.gyre;

import helix.geometry.Mesh3d;

/** Represents one part of a `Model3d`: a mesh drawn with a material. */
extern class MeshPart3d {
	/** Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this model alone. */
	var meshHandle:ResourceHandle<Mesh3d>;

	/** Gets or sets the material the mesh is drawn with. It is shared with the other models loaded from the same file until another
		material is assigned. */
	var material:Material3d;

	/** Gets or sets a value indicating whether the part is drawn. True by default. */
	var visible:Bool;
}
