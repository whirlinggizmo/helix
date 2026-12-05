package helix.gyre;

import helix.services.models.Model3D;

/** Represents an instance of a model, placed in a scene: its parts, each a mesh drawn with a material, lit by the scene's lights.

	A model (`Model3D`) is a resource, loaded once by `Resources.loadModel3D`. An instance is the application's own object. The
	meshes and textures are shared with every instance of the same model, and the list of parts is the instance's own. A part's mesh
	or material is replaced on one instance without a change to the others.

	Instances with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one. A skinned
	instance is posed by the `Skeleton3DInstance` it is added under. A skinned instance added anywhere else is drawn in its bind
	pose.

	```haxe
	import helix.gyre.Model3DInstance;

	var barrel = resources.loadModel3D("assets/models/barrel.glb");
	var first = root.add(new Model3DInstance(barrel));
	var second = root.add(new Model3DInstance(barrel));
	second.parts[0].material = rusted;
	``` */
extern class Model3DInstance extends Node3D {
	/** Creates an instance of a model.

		@param model  The model, from `Resources.loadModel3D`. Its meshes are drawn once the model is ready. */
	function new(model:Model3D);

	/** Gets or sets the model this is an instance of. When another model is assigned, the parts are replaced by that model's. */
	var model:Model3D;

	/** Gets the instance's parts, one for each mesh of its model. The array is the instance's own. It is empty until the model is
		ready, and it is changed only by assigning `model`. */
	var parts(default, null):Array<Model3DPart>;

	/** Gets or sets the color the instance's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials
		are drawn as authored. */
	var tint:Int;

	/** Gets or sets a material used for every part in place of the part's own, or null for each part's own. Null by default. */
	var material:Material3D;
}
