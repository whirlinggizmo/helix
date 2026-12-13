package helix.formats.gltf;

/** Represents one mesh of a glTF model: its name and its primitives, each drawn with a material of its own.

	A mesh is read from the file's `meshes`, as `GltfFile.meshes` lists them; nodes name it by its index there. */
class GltfMesh {
	/** Gets the mesh's name: empty when the file doesn't have one. */
	public final name:String;

	/** Gets the mesh's primitives, in the file's order. */
	public final primitives:Array<GltfPrimitive>;

	/** Gets the mesh's custom properties, its `extras`: a Blender mesh's custom properties. Empty when it doesn't have any. */
	public final extras:GltfExtras;

	@:allow(helix.formats.gltf)
	function new(name:String, primitives:Array<GltfPrimitive>, extras:GltfExtras) {
		this.extras = extras;
		this.name = name;
		this.primitives = primitives;
	}
}
