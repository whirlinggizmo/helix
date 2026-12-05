package helix.gyre;

import helix.math.Matrix4;
import helix.services.models.Model3D;

/** Represents an instance of a skeleton, placed in a scene and posed by animation clips. The skinned model instances added under
	it are drawn in its pose.

	A skeleton (`Skeleton3D`) and its clips are resources, loaded with their model. The pose and the layers that drive it are the
	instance's own, so each character has a skeleton instance. A character built from parts (a head, a body, legs and feet, each a
	model skinned to the same skeleton) is one skeleton instance with four model instances under it. A part is replaced while clips
	play, and the new part is drawn in the current pose. The clips may be provided by a model of their own, as long as its skeleton's
	bones have the same names.

	```haxe
	import helix.gyre.Model3DInstance;
	import helix.gyre.Skeleton3DInstance;

	var warden = root.add(new Skeleton3DInstance(head));
	warden.add(new Model3DInstance(head));
	warden.add(new Model3DInstance(body));
	warden.addClips(animations);
	warden.base.play("CharacterArmature|Run");
	var upper = warden.createLayer("Spine");
	upper.play("CharacterArmature|Sword_Slash", 0.2, false);
	``` */
extern class Skeleton3DInstance extends Node3D {
	/** Creates an instance of a model's skeleton. The model's clips are added.

		@param model  A model with a skeleton. The pose is the rest pose until the model is ready and a clip is played. */
	function new(model:Model3D);

	/** Gets the layer posing the whole skeleton. */
	var base(default, null):AnimationLayer3D;

	/** Gets the layers created by `createLayer`, in the order they are applied, after `base`. The array is the instance's own. It is
		changed only through `createLayer`. */
	var layers(default, null):Array<AnimationLayer3D>;

	/** Gets the names of the clips that may be played. The array is the instance's own. It is changed only through `addClips`. */
	var clipNames(default, null):Array<String>;

	/** Adds a model's animation clips to the clips that may be played. A clip added earlier under the same name is replaced.

		@param model  A model with clips, such as one loaded from an animations asset. */
	function addClips(model:Model3D):Void;

	/** Creates a layer posing one bone and the bones under it, over the layers before it. With a layer created for "Spine", an attack
		is played on the upper body while the legs are posed by `base`.

		@param bone  The name of the bone the layer starts at.
		@return  The layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone. */
	function createLayer(bone:String):AnimationLayer3D;

	/** Creates a node that follows a bone, for a weapon in a hand. Nodes added under it follow the bone through every clip.

		@param bone  The bone's name.
		@return  The node, a child of the skeleton instance, or null when the skeleton doesn't contain the bone. */
	function createBoneNode(bone:String):Node3D;

	/** Computes a bone's world transform in the current pose, as a matrix.

		@param bone  The bone's name.
		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged. */
	function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4;
}
