package helix.gyre;

import helix.geometry.Mesh3D;

/** Represents a mesh drawn in a scene with one material: a ground plane, a projectile, a ring drawn by a shader.

	Nodes with the same mesh and material are drawn as one instanced draw. */
extern class MeshNode3D extends Node3D {
	/** Creates a node drawing a mesh.

		@param mesh  The mesh, such as `Mesh3D.fromPlane(40, 40, 1, 1)` or `Mesh3D.fromSphere(0.1, 8, 6)`.
		@param material  Optional. The material. A new `Material3D` is created when omitted. */
	function new(mesh:Mesh3D, ?material:Material3D);

	/** Gets or sets the mesh drawn. */
	var mesh:Mesh3D;

	/** Gets or sets the material the mesh is drawn with. */
	var material:Material3D;
}
