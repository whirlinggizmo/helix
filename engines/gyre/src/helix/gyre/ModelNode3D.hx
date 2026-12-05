package helix.gyre;

import helix.services.models.Model3D;

/** Represents a model drawn in a scene: its meshes with their materials, lit by the scene's lights.

	Nodes with the same model are drawn as one instanced draw, so 200 of them cost little more than one. A skinned model is posed by
	the `Rig3D` it is attached to. A skinned model added anywhere else is drawn in its bind pose. */
extern class ModelNode3D extends Node3D {
	/** Creates a node drawing a model.

		@param model  The model, from `Loader.loadModel`. It is shared by every node created with it. */
	function new(model:Model3D);

	/** Gets the model drawn. */
	var model(default, null):Model3D;

	/** Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials are
		drawn as authored. */
	var tint:Int;

	/** Gets or sets a material used for every mesh in place of the model's own, or null for the model's own. Null by default. */
	var material:Material3D;
}
