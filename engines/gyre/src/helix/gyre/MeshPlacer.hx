package helix.gyre;

import helix.math.Matrix4;

/** Places a model's meshes apart from the model (`Model3d.placer`), for the passes that draw them, cast their shadows and test rays. ModelNodes is the one
	kind, linked by `Model3d.findFileNode` alone, so an application that doesn't move a part of a model doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class MeshPlacer {
	function new() {}

	// The world matrix a mesh is drawn with, by its index among the model's meshes: the model's own, passed in, for a mesh that isn't
	// placed apart, and null for one that isn't drawn. As the nodes are drawn between two steps, or as the simulation sets them.
	function place(index:Int, world:Matrix4, drawn:Bool):Null<Matrix4>
		return world;
}
