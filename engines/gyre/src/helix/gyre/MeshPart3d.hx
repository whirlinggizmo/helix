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

	/** Gets or sets a value indicating whether the part is drawn. True by default. */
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
