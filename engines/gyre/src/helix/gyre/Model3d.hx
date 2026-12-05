package helix.gyre;

import helix.geometry.Mesh3d;
import helix.math.Matrix4;

/** Represents a model placed in a scene: its parts, each a mesh drawn with a material, lit by the scene's lights, and the pose of its
	skeleton when it has one.

	A model is an object, the application's own. A glTF file is an asset, and the meshes, textures, skeleton and clips read from it
	are resources, shared by every model loaded from that file. Each `Resources.loadModel3d` returns a new model, and the file is read
	once. A part's mesh or material is replaced on one model without a change to the others.

	Models with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one.

	A skinned model is posed by clips, played by its layers (`base`, `createLayer`). A character built from several files, each a
	model skinned to the same skeleton, is posed by one of them: the others are bound to it (`bindSkeleton`) and added under it.

	```haxe
	import helix.gyre.Model3d;

	var warden = root.add(resources.loadModel3d("assets/characters/Adventurer_Head.glb"));
	var body = warden.add(resources.loadModel3d("assets/characters/Adventurer_Body.glb"));
	body.bindSkeleton(warden);
	warden.addClips(resources.loadModel3d("assets/characters/Animations.glb"));
	warden.base.play("CharacterArmature|Run");
	warden.createLayer("Spine").play("CharacterArmature|Sword_Slash", 0.2, false);
	``` */
extern class Model3d extends Node3d {
	/** Creates a model with one part: a mesh the application generated, drawn with a material.

		@param mesh  The mesh, such as `Mesh3d.fromPlane(40, 40, 1, 1)` or `Mesh3d.fromSphere(0.1, 8, 6)`.
		@param material  Optional. The material. A new `Material3d` is created when omitted.
		@return  The model. */
	static function fromMesh(mesh:Mesh3d, ?material:Material3d):Model3d;

	/** Gets the model's parts, one for each mesh. The array is the model's own. It is empty until the model's file is loaded. */
	var parts(default, null):Array<ModelPart3d>;

	/** Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials are
		drawn as authored. */
	var tint:Int;

	/** Gets or sets a material used for every part in place of the part's own, or null for each part's own. Null by default. */
	var material:Material3d;

	/** Gets the layer posing the whole skeleton, or null when the model doesn't have a skeleton. */
	var base(default, null):AnimationLayer3d;

	/** Gets the layers created by `createLayer`, in the order they are applied, after `base`. The array is the model's own. It is
		changed only through `createLayer`. */
	var layers(default, null):Array<AnimationLayer3d>;

	/** Gets the names of the clips that may be played. The array is the model's own. It is changed only through `addClips`. */
	var clipNames(default, null):Array<String>;

	/** Adds another model's animation clips to the clips this model may play. A clip added earlier under the same name is replaced.

		@param from  A model with clips, such as one loaded from an animations file. Its bones' names are matched to this model's. */
	function addClips(from:Model3d):Void;

	/** Creates a layer posing one bone and the bones under it, over the layers before it. With a layer created for "Spine", an attack
		is played on the upper body while the legs are posed by `base`.

		@param bone  The name of the bone the layer starts at.
		@return  The layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone. */
	function createLayer(bone:String):AnimationLayer3d;

	/** Binds this model's skin to another model's skeleton, so this model is drawn in the other's pose, matched by bone name. The
		model's own layers are then ignored. A model bound to itself, or with `null`, is posed by its own layers again.

		@param owner  The model whose pose is followed, or null.
		@return  False when this model isn't skinned or the owner's skeleton doesn't contain a bone it requires. In that case the model
			is unchanged. */
	function bindSkeleton(owner:Model3d):Bool;

	/** Creates a node that follows a bone, for a weapon in a hand. Nodes added under it follow the bone through every clip.

		@param bone  The bone's name.
		@return  The node, a child of the model, or null when the skeleton doesn't contain the bone. */
	function createBoneNode(bone:String):Node3d;

	/** Computes a bone's world transform in the current pose, as a matrix.

		@param bone  The bone's name.
		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged. */
	function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4;
}
