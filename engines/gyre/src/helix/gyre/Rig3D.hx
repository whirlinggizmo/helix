package helix.gyre;

import helix.math.Matrix4;
import helix.services.models.Model3D;

/** Represents a skeleton posed by animation clips, with the skinned models attached to it drawn in its pose.

	A character built from parts (a head, a body, legs and feet, each a model on the same skeleton) is one rig with four models
	attached. A part is replaced while the rig plays, and the new part is drawn in the current pose. The clips may be provided by a
	model of their own, such as an animations file, as long as its skeleton's bones have the same names.

	```haxe
	import helix.gyre.Rig3D;

	var rig = root.add(new Rig3D(head));
	rig.attach(body);
	rig.addClips(animations);
	rig.base.play("CharacterArmature|Run");
	var upper = rig.createLayer("Spine");
	upper.play("CharacterArmature|Sword_Slash", 0.2, false);
	``` */
extern class Rig3D extends Node3D {
	/** Creates a rig from a skinned model's skeleton, with that model attached.

		@param model  A skinned model. Its skeleton becomes the rig's, and its clips are added. */
	function new(model:Model3D);

	/** Gets the layer posing the whole skeleton. */
	var base(default, null):AnimationLayer3D;

	/** Gets the layers created by `createLayer`, in the order they are applied, after `base`. The array is the rig's own. It is
		changed only through `createLayer`. */
	var layers(default, null):Array<AnimationLayer3D>;

	/** Gets the names of the clips that may be played. The array is the rig's own. It is changed only through `addClips`. */
	var clipNames(default, null):Array<String>;

	/** Attaches a skinned model to the rig, drawn in the rig's pose.

		@param model  A model skinned to a skeleton with the same bone names.
		@return  The node drawing it, a child of the rig. Its `tint` and `material` are set as on any model node. */
	function attach(model:Model3D):ModelNode3D;

	/** Detaches a model's node from the rig and disposes the node.

		@param part  A node returned by `attach`. */
	function detach(part:ModelNode3D):Void;

	/** Adds a model's animation clips to the clips that may be played. A clip added earlier under the same name is replaced.

		@param model  A model with clips, such as an animations file. */
	function addClips(model:Model3D):Void;

	/** Creates a layer posing one bone and the bones under it, over the layers before it. With a layer created for "Spine", an attack
		is played on the upper body while the legs are posed by `base`.

		@param bone  The name of the bone the layer starts at.
		@return  The layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone. */
	function createLayer(bone:String):AnimationLayer3D;

	/** Creates a node that follows a bone, for a weapon in a hand. Nodes added under it follow the bone through every clip.

		@param bone  The bone's name.
		@return  The node, a child of the rig, or null when the skeleton doesn't contain the bone. */
	function createBoneNode(bone:String):Node3D;

	/** Computes a bone's world transform in the current pose, as a matrix.

		@param bone  The bone's name.
		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged. */
	function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4;
}
