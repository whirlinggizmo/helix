package helix.gyre;

import helix.geometry.Mesh3D;

/** Represents one part of a `Model3DInstance`: a mesh drawn with a material. */
extern class Model3DPart {
	/** Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this instance alone. */
	var mesh:Mesh3D;

	/** Gets or sets the material the mesh is drawn with. It is shared with the other instances of the same model until another
		material is assigned. */
	var material:Material3D;

	/** Gets or sets a value indicating whether the part is drawn. True by default. */
	var visible:Bool;
}
