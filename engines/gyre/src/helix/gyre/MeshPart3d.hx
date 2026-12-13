package helix.gyre;

import helix.geometry.Mesh3d;

/** Represents one part of a `Model3d`: a mesh drawn with a material. */
class MeshPart3d {
	/** Gets or sets the mesh drawn, a shared resource. Assigning another mesh changes this model alone. The part retains it. */
	public var meshHandle(default, set):ResourceHandle<Mesh3d> = ResourceHandle.none;

	/** Gets or sets the material the mesh is drawn with. A file's material is shared with the other models created with the same file's
		data, until another material is assigned to this part (`Resources.cloneMaterial3d` for a copy). When the file changes in
		development, the part is assigned its mesh's material in the changed file, unless another material was assigned to it. The part
		retains it. */
	public var materialHandle(default, set):ResourceHandle<Material3d> = ResourceHandle.none;

	/** Gets the part's name in its file: its glTF node's, or its mesh's when its node doesn't have one (an OBJ file's object's, or its
		group's), as written, its ending included (`"SpawnZone-hidden"`). Empty for a part of `Model3d.fromMesh`. */
	@:allow(helix.gyre)
	public var name(default, null):String = "";

	/** Gets or sets a value indicating whether the part is drawn. True by default, false for a part a glTF file marks `-hidden` or
		`-colonly` (`Model3d`). */
	public var visible:Bool = true;

	// Created by its model, which retains the mesh and the material through it.

	@:allow(helix.gyre)
	function new(meshHandle:ResourceHandle<Mesh3d>, materialHandle:ResourceHandle<Material3d>) {
		this.meshHandle = meshHandle;
		this.materialHandle = materialHandle;
	}

	// Whether the part's uses ended, as its model is disposed or its parts created again.
	var ended = false;

	// The part's uses of its mesh and its material ended.

	@:allow(helix.gyre)
	function endUses():Void {
		if (ended)
			return;
		ended = true;
		Resources.endObjectUse(meshHandle);
		Resources.endObjectUse(materialHandle);
	}

	function set_meshHandle(value:ResourceHandle<Mesh3d>):ResourceHandle<Mesh3d> {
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
