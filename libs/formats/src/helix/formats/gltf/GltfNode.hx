package helix.formats.gltf;

import helix.math.Matrix4;
import helix.math.Transform3d;

/** Represents one node of a glTF model: its name, its mesh, its children and its transform relative to its parent.

	A node is read from the file's `nodes`, as `GltfFile.nodes` lists them; its children and its mesh are indices into `GltfFile.nodes`
	and `GltfFile.meshes`. A node's world transform is its own composed with its ancestors', from a root in `GltfFile.sceneNodeIndices` down. */
class GltfNode {
	/** Gets the node's name: empty when the file doesn't have one. */
	public final name:String;

	/** Gets the index of the node's mesh in `GltfFile.meshes`, or -1 when it doesn't have one. */
	public final meshIndex:Int;

	/** Gets the indices of the node's children in `GltfFile.nodes`: empty when it doesn't have any. */
	public final childIndices:Array<Int>;

	/** Gets the node's transform relative to its parent: its `matrix`, or its scale, then rotation, then translation, applied in that
		order. Identity when the file doesn't have one. */
	public final transform:Matrix4;

	/** Gets the node's translation, rotation and scale relative to its parent: as the file writes them, or its matrix decomposed; an
		animation's channels replace these. */
	public final local:Transform3d;

	/** Gets the index of the node's skin in `GltfFile.skins`, or -1 when it doesn't have one. */
	public final skinIndex:Int;

	/** Gets the node's custom properties, its `extras`: a Blender object's custom properties. Empty when it doesn't have any. */
	public final extras:GltfExtras;

	@:allow(helix.formats.gltf)
	function new(name:String, meshIndex:Int, childIndices:Array<Int>, transform:Matrix4, local:Transform3d, skinIndex:Int, extras:GltfExtras) {
		this.extras = extras;
		this.name = name;
		this.meshIndex = meshIndex;
		this.childIndices = childIndices;
		this.transform = transform;
		this.local = local;
		this.skinIndex = skinIndex;
	}
}
