package helix.gyre;

import helix.formats.gltf.GltfExtras;
import helix.geometry.MeshData;

/** Represents one mesh of a `Model3d`: a mesh's data drawn with a material, placed where its file places it. A model creates its meshes
	from its data (`Model3d.meshes`). */
class Mesh3d {
	/** Gets or sets the mesh's data drawn, a shared resource. Assigning other data changes this model alone. The mesh retains it. */
	public var meshHandle(default, set):ResourceHandle<MeshData> = ResourceHandle.none;

	/** Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's
		data, until another material is assigned to this mesh (`Resources.cloneMaterial3d` for a copy). When the file changes in
		development, the mesh is assigned its material in the changed file, unless another material was assigned to it. The mesh retains
		it. */
	public var materialHandle(default, set):ResourceHandle<Material3d> = ResourceHandle.none;

	/** Gets the mesh's name in its file: its glTF node's, or its mesh's when its node doesn't have one (an OBJ file's object's, or its
		group's), as written, its ending included (`"SpawnZone-hidden"`). Empty for a mesh of `Model3d.fromMesh`. */
	@:allow(helix.gyre)
	public var name(default, null):String = "";

	/** Gets the mesh's custom properties in its glTF file: its node's (a Blender object's custom properties), or its mesh's when its
		node doesn't have any. Empty for a mesh of an OBJ file or of `Model3d.fromMesh`. */
	@:allow(helix.gyre)
	public var extras(default, null):GltfExtras = GltfExtras.empty;

	/** Gets a value indicating whether the mesh is a nav mesh, the walkable area of a level: a mesh its file marks `-navmesh` or
		`navmesh: true` (`Model3d`). A nav mesh isn't drawn and doesn't have a mesh collider. */
	@:allow(helix.gyre)
	public var isNavMesh(default, null):Bool = false;

	/** Gets or sets a value indicating whether the mesh is drawn. True by default, false for a mesh its file marks `-hidden`,
		`-colonly`, `visible: false` or as a nav mesh (`Model3d`). */
	public var visible:Bool = true;

	/** Gets a value indicating whether `Model3d.createMeshColliders` creates a collider for this mesh. When any of the model's meshes is
		marked `-col`, `-colonly` or `collider: true` (`Model3d`), only those have colliders. Otherwise every mesh has one, except a nav
		mesh. */
	@:allow(helix.gyre)
	public var hasCollider(default, null):Bool = true;

	/** Creates a collider of the triangles of the mesh's data (`MeshShape3d`), placed where the mesh is drawn at rest, as a child of its
		model, so it moves with it: a level, a building. It is a `Collider3d` as any other, of group 1 and solid, named for the mesh. Models
		created with the same data share the shape, so each mesh's triangles are read once.

		@return  The collider, or null when the mesh's model is disposed. */
	public function createCollider():Null<Collider3d>
		return model == null || model.disposed ? null : MeshColliders.create(model, this);

	// The model the mesh is one of, and its index among the model's meshes.
	@:allow(helix.gyre)
	var model:Null<Model3d> = null;
	@:allow(helix.gyre)
	var index = 0;

	// Created by its model, which retains the mesh's data and the material through it.

	@:allow(helix.gyre)
	function new(meshHandle:ResourceHandle<MeshData>, materialHandle:ResourceHandle<Material3d>) {
		this.meshHandle = meshHandle;
		this.materialHandle = materialHandle;
	}

	// Whether the mesh's uses ended, as its model is disposed or its meshes created again.
	var ended = false;

	// The mesh's uses of its data and its material ended.

	@:allow(helix.gyre)
	function endUses():Void {
		if (ended)
			return;
		ended = true;
		Resources.endObjectUse(meshHandle);
		Resources.endObjectUse(materialHandle);
	}

	function set_meshHandle(value:ResourceHandle<MeshData>):ResourceHandle<MeshData> {
		if (!ended && value != meshHandle) {
			Resources.beginObjectUse(value);
			Resources.endObjectUse(meshHandle);
		}
		return meshHandle = value;
	}

	function set_materialHandle(value:ResourceHandle<Material3d>):ResourceHandle<Material3d> {
		if (!ended && value != materialHandle) {
			Resources.beginObjectUse(value);
			Resources.endObjectUse(materialHandle);
		}
		return materialHandle = value;
	}
}
