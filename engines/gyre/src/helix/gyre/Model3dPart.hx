package helix.gyre;

import helix.geometry.Mesh3d;

/** Represents one part of a `Model3dInstance`: a mesh drawn with a material. */
extern class Model3dPart {
	/** Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this instance alone. */
	var mesh:Mesh3d;

	/** Gets or sets the material the mesh is drawn with. It is shared with the other instances of the same model until another
		material is assigned. */
	var material:Material3d;

	/** Gets or sets a value indicating whether the part is drawn. True by default. */
	var visible:Bool;
}
