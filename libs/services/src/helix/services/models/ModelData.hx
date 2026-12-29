package helix.services.models;

import helix.services.images.EncodedImageData;
import helix.formats.gltf.GltfExtras;
import helix.formats.gltf.GltfMaterial;
import helix.geometry.Animation3d;
import helix.geometry.MeshData;
import helix.geometry.Skeleton3d;
import helix.geometry.Skin3d;
import helix.math.Matrix4;

/** Represents a model as `Models` reads it: its meshes, with their nodes' transforms applied to them, its materials, and its images
	decoded for the GPU (`EncodedImageData`). A glTF file and an OBJ file produce the same kinds: an OBJ file's materials are converted to
	glTF materials (`materials`), and it doesn't have a skeleton, skins or animations. */
class ModelData {
	/** Gets the file it was read from, as the assets name it. */
	public final path:String;

	/** Gets the meshes, each node's triangles in the scene's order: its transform in their positions, normals and tangents, but for a
		skinned mesh's (`meshSkinIndices`), whose vertices are as the file stores them, in the space its skin binds them in, as glTF has it.
		An OBJ file's are a mesh for each object, group and material (`ObjFile.computeParts`), in the order of their first faces, their
		texture coordinates' v running down the image as glTF's do. */
	public final meshes:Array<MeshData>;

	/** Gets the index of each mesh's material in `materials`, beside it in `meshes`; -1 for a mesh without one (an OBJ file's faces
		before any `usemtl`). */
	public final meshMaterialIndices:Array<Int>;

	/** Gets the index of each mesh's skin in `skins`, beside it in `meshes`; -1 for a mesh without one. */
	public final meshSkinIndices:Array<Int>;

	/** Gets the index of the bone in `skeleton` that each mesh's node is under, or is, beside it in `meshes`, such as a sword's in a hand;
		-1 for a skinned mesh, whose skin names its bones, and for one that isn't under a bone. */
	public final meshBoneIndices:Array<Int>;

	/** Gets each mesh's node's transform in the model, beside it in `meshes`. A mesh without a skin has it in its vertices already; a
		skinned one hasn't, and doesn't require it: its skin's matrices place it in the model. It is retained for an engine that places
		skinned meshes by their nodes anyway, as raylib does. An OBJ file's are identities. */
	public final meshTransforms:Array<Matrix4>;

	/** Gets the index of each mesh's node in `nodes`, beside it in `meshes`; -1 for a mesh of an OBJ file that isn't in an object. */
	public final meshNodeIndices:Array<Int>;

	/** Gets the name of each mesh's node, beside it in `meshes`: empty for a node without one. An OBJ file's are its objects' names
		(`ObjPart.objectName`). */
	public final meshNodeNames:Array<String>;

	/** Gets the name of the file's mesh each mesh is a primitive of, beside it in `meshes`: empty for a mesh without one. An OBJ file's
		are its groups' names (`ObjPart.groupName`). */
	public final meshNames:Array<String>;

	/** Gets the custom properties of each mesh's node (`GltfNode.extras`), beside it in `meshes`. An OBJ file's are empty. */
	public final meshNodeExtras:Array<GltfExtras>;

	/** Gets the custom properties of the file's mesh each mesh is a primitive of (`GltfMesh.extras`), beside it in `meshes`. An OBJ
		file's are empty. */
	public final meshExtras:Array<GltfExtras>;

	/** Gets the nodes of the file's scene, parents first, those without a mesh included. An OBJ file's are its objects, each at the
		model's origin. */
	public final nodes:Array<ModelNode>;

	/** Gets the skeleton its skinned meshes follow: every node any of the file's skins names as a joint, and the nodes above them, each a
		bone (its node's name, its parent, its node's own transform at rest), parents first; null for a model without skins. */
	public final skeleton:Null<Skeleton3d>;

	/** Gets the skins, as the file has them, their bones the skeleton's. */
	public final skins:Array<Skin3d>;

	/** Gets the animations of the skeleton's bones, each the file's animation's channels that move them (translation, rotation, scale);
		a channel moving another node, or morph weights, is omitted. Empty without a skeleton. */
	public final animations:Array<Animation3d>;

	/** Gets the materials, as the file has them; a material names its images by their index in `images`.

		An OBJ file's are its `usemtl` names' materials, in `ObjFile.materialNames`' order, each converted to a glTF material: its name;
		its diffuse color and opacity (`MtlMaterial.computeDiffuse` and `computeOpacity`) the base color factor, its diffuse texture the
		base color image; its metalness and roughness `computeMetalness` and `computeRoughness`, without a metallic-roughness image; its
		normal map `computeNormalTexturePath`'s; its emissive color (`computeEmission`) the emissive factor, white when it names an
		emissive texture with that color black, and that texture the emissive image. It doesn't have an occlusion image. A name that isn't
		defined by any library is a material of every default. */
	public final materials:Array<GltfMaterial>;

	/** Gets the images, each decoded for the GPU with its file's bytes, by their index in the file; null for one that couldn't be read or
		decoded (the failure logged). An OBJ file's are the textures its materials name, each file once, in the order they are first
		named. */
	public final images:Array<Null<EncodedImageData>>;

	@:allow(helix.services.models)
	function new(path:String, meshes:Array<MeshData>, meshMaterialIndices:Array<Int>, meshSkinIndices:Array<Int>, meshBoneIndices:Array<Int>,
			meshTransforms:Array<Matrix4>, meshNodeIndices:Array<Int>, meshNodeNames:Array<String>, meshNames:Array<String>, meshNodeExtras:Array<GltfExtras>,
			meshExtras:Array<GltfExtras>, nodes:Array<ModelNode>, skeleton:Null<Skeleton3d>, skins:Array<Skin3d>, animations:Array<Animation3d>,
			materials:Array<GltfMaterial>, images:Array<Null<EncodedImageData>>) {
		this.path = path;
		this.meshes = meshes;
		this.meshMaterialIndices = meshMaterialIndices;
		this.meshSkinIndices = meshSkinIndices;
		this.meshBoneIndices = meshBoneIndices;
		this.meshTransforms = meshTransforms;
		this.meshNodeIndices = meshNodeIndices;
		this.meshNodeNames = meshNodeNames;
		this.meshNames = meshNames;
		this.meshNodeExtras = meshNodeExtras;
		this.meshExtras = meshExtras;
		this.nodes = nodes;
		this.skeleton = skeleton;
		this.skins = skins;
		this.animations = animations;
		this.materials = materials;
		this.images = images;
	}

	/** Returns the index of the first animation of a name.

		@param name  The name.
		@return  Its index in `animations`, or -1 when there isn't one. */
	public function findAnimation(name:String):Int {
		for (i => animation in animations)
			if (animation.name == name)
				return i;
		return -1;
	}

	/** Frees each image's decoded image still retained (`EncodedImageData.dispose`): those that weren't uploaded. The meshes, materials and
		each image's `encoded` stay. */
	public function dispose():Void {
		for (image in images)
			if (image != null)
				image.dispose();
	}
}
