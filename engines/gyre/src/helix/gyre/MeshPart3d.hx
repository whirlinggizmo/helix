package helix.gyre;

import helix.geometry.Mesh3d;

/** Represents one part of a `Model3d`: a mesh drawn with a material. */
extern class MeshPart3d {
	/** Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this model alone. The part retains it. */
	var meshHandle:ResourceHandle<Mesh3d>;

	/** Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's
		data, until another material is assigned to this part (`Resources.cloneMaterial3d` for a copy). The part retains it. */
	var materialHandle:ResourceHandle<Material3d>;

	/** Gets or sets a value indicating whether the part is drawn. True by default. */
	var visible:Bool;
}
