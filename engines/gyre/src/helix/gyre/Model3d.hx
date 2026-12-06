package helix.gyre;

import helix.geometry.Mesh3d;
import helix.math.Matrix4;
import helix.math.Vector3;
import helix.services.models.ModelData;

/** Represents a model placed in a scene: its parts, each a mesh drawn with a material, lit by the scene's lights, and the pose of its
	skeleton when it has one.

	A model is an object, the application's own. A glTF file is an asset, and the meshes, materials, textures, skeleton and animations read
	from it are resources, shared by every model created with that file's data (`Resources.loadModelData`). The file is read once. A
	part's mesh or material is replaced on one model without a change to the others.

	Models with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one.

	A skinned model is posed by animations, played by its layers (`base`, `createLayer`). The animations in its own data are played
	by name, and those of another file are added (`addAnimations`). A character built from several files, each a
	model of the same skeleton, is posed by one of them: the others are bound to it (`bindSkeleton`) and added under it. A
	weapon file of that skeleton, its mesh placed under the hand's bone, is bound in the same way.

	```haxe
	import helix.gyre.Model3d;

	var warden = root.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Head.glb")));
	var body = warden.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Body.glb")));
	body.bindSkeleton(warden);
	var sword = warden.add(new Model3d(resources.loadModelData("assets/characters/Sword.glb")));
	sword.bindSkeleton(warden);
	warden.addAnimations(resources.loadAnimationData("assets/characters/Animations.glb"));
	warden.base.play("CharacterArmature|Run");
	warden.createLayer("Abdomen").play("CharacterArmature|Sword_Slash", 0.2, false);
	``` */
extern class Model3d extends Node3d {
	/** Creates a model.

		@param modelDataHandle  Optional. The handle of the model's data, from `Resources.loadModelData`. A model without one
			doesn't have parts. */
	function new(?modelDataHandle:ResourceHandle<ModelData>);

	/** Gets or sets the data the model is created from, or `ResourceHandle.none`. When it is set, the parts are created again, and a material or a
		mesh replaced on a part is discarded. Data of the same skeleton, matched by bone name, retains the layers, their animations
		playing where they are, the animations added, and the models bound to this one, so an outfit's part is swapped without a
		jump. Data of another skeleton discards them. A model bound to another (`bindSkeleton`) remains bound when its own handle is
		set to data of the same skeleton. The parts exist as soon as the handle is assigned when its data is ready, and once it is
		ready otherwise. */
	var modelDataHandle:ResourceHandle<ModelData>;

	/** Creates a model with one part: a mesh the application generated, drawn with a material. The part retains each.

		@param meshHandle  The mesh's handle, from `Resources.createMesh3d`, such as `resources.createMesh3d(Mesh3d.fromPlane(40, 40, 1, 1))`.
		@param materialHandle  Optional. The material's handle, from `Resources.createMaterial3d`. When omitted, a material is created
			with `createMaterial3d`'s defaults, used by this model alone and released with it.
		@return  The model. */
	static function fromMesh(meshHandle:ResourceHandle<Mesh3d>, ?materialHandle:ResourceHandle<Material3d>):Model3d;

	/** Gets the model's parts, one for each mesh. The array is the model's own. It is empty until the model's data is ready. */
	var parts(default, null):Array<MeshPart3d>;

	/** Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials are
		drawn as authored. */
	var tint:Int;

	/** Gets or sets a material used for every part in place of the part's own, or `ResourceHandle.none` for each part's own, which is
		the default. The model retains it. */
	var materialHandle:ResourceHandle<Material3d>;

	/** Gets the layer posing the whole skeleton, or null when the model doesn't have a skeleton. */
	var base(default, null):AnimationLayer3d;

	/** Gets the layers created by `createLayer`, in the order they are applied, after `base`. The array is the model's own. It is
		changed only through `createLayer`. */
	var layers(default, null):Array<AnimationLayer3d>;

	/** Gets the names of the animations that may be played: those of the model's data, then those added. The array is the model's
		own. It is changed only by `modelDataHandle` and `addAnimations`. */
	var animationNames(default, null):Array<String>;

	/** Adds an asset's animations to those this model may play. An animation added earlier under the same name is replaced. They are
		added once the resource is ready, and added again when it is replaced.

		@param animationDataHandle  The animations' handle, from `Resources.loadAnimationData`. Their bones' names are matched to this model's. */
	function addAnimations(animationDataHandle:ResourceHandle<AnimationData>):Void;

	/** Creates a layer posing one bone and the bones under it, over the layers before it. With a layer created for "Abdomen", an attack
		is played on the upper body while the legs are posed by `base`.

		@param bone  The name of the bone the layer starts at.
		@return  The layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone. */
	function createLayer(bone:String):AnimationLayer3d;

	/** Binds this model to another model's skeleton, so this model is drawn in the other's pose, matched by bone name: a skinned
		mesh by its skin, and a mesh its file places under a bone, such as a sword in a hand, by that bone. The model's own layers
		are then ignored. A model bound to itself, or with `null`, is posed by its own layers again.

		@param owner  The model whose pose is followed, or null.
		@return  False when this model doesn't have a skin or a mesh under a bone, or the owner's skeleton doesn't contain a bone it requires. In that case the model
			is unchanged. */
	function bindSkeleton(owner:Model3d):Bool;

	/** Creates a node that follows a bone, for a node of the application's own in a hand, such as a light. Nodes added under it
		follow the bone through every animation. A weapon file of the same skeleton is bound with `bindSkeleton` instead.

		@param bone  The bone's name.
		@return  The node, a child of the model, or null when the skeleton doesn't contain the bone. */
	function createBoneNode(bone:String):Node3d;

	/** Computes a bone's world transform in the current pose, as a matrix.

		@param bone  The bone's name.
		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged. */
	function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4;

	/** Sets a float uniform of this model's surface shaders for this model alone, over its materials' value of that name. Models with
		the same mesh and material are still drawn as one instanced draw, each with its own value. A uniform a shader doesn't declare
		is ignored.

		@param name  The uniform's name in the shader.
		@param value  The value. */
	function setFloat(name:String, value:Float):Void;

	/** Returns a float uniform set on this model.

		@param name  The uniform's name in the shader.
		@return  The value, or 0 for a uniform that wasn't set on this model. */
	function getFloat(name:String):Float;

	/** Sets a vec3 uniform of this model's surface shaders for this model alone, over its materials' value of that name.

		@param name  The uniform's name in the shader.
		@param x  The first component.
		@param y  The second component.
		@param z  The third component. */
	function setVector(name:String, x:Float, y:Float, z:Float):Void;

	/** Returns a vec3 uniform set on this model.

		@param name  The uniform's name in the shader.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The vector, which is zero for a uniform that wasn't set on this model. */
	function getVector(name:String, ?out:Vector3):Vector3;

	/** Sets a vec4 uniform of this model's surface shaders from a color for this model alone, over its materials' value of that
		name. The color is converted to linear light.

		@param name  The uniform's name in the shader.
		@param color  The color, `0xAARRGGBB`. */
	function setColor(name:String, color:Int):Void;

	/** Returns a color uniform set on this model.

		@param name  The uniform's name in the shader.
		@return  The color, `0xAARRGGBB`, or 0 for a uniform that wasn't set on this model. */
	function getColor(name:String):Int;
}
