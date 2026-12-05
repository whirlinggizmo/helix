package helix.gyre;

import helix.geometry.Mesh3D;

/** Represents an instance of a mesh, placed in a scene and drawn with one material: a ground plane, a projectile, a ring drawn by
	a shader.

	A mesh (`Mesh3D`) is a resource, and may be shared by many instances. Instances with the same mesh and material are drawn as one
	instanced draw. */
extern class Mesh3DInstance extends Node3D {
	/** Creates an instance of a mesh.

		@param mesh  The mesh, such as `Mesh3D.fromPlane(40, 40, 1, 1)` or `Mesh3D.fromSphere(0.1, 8, 6)`.
		@param material  Optional. The material. A new `Material3D` is created when omitted. */
	function new(mesh:Mesh3D, ?material:Material3D);

	/** Gets or sets the mesh drawn. */
	var mesh:Mesh3D;

	/** Gets or sets the material the mesh is drawn with. */
	var material:Material3D;
}
