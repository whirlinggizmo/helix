package helix.gyre;

import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Vector3;

/** The collider of a model's mesh's triangles (`Mesh3d.createCollider`), its shape shared by the models of the same data. Linked by the
	call alone. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ModelParts)
class MeshColliders {
	// The collider of a model's mesh, a child of the model.
	static function create(model:Model3d, mesh:Mesh3d):Collider3d {
		var i = mesh.index;
		var data = model.modelHandle != ResourceHandle.none ? model.modelHandle.resource : null;
		var from = data != null ? ModelParts.of(data) : null;
		// The data's shape of the mesh, shared with the other models of the data, unless the mesh's data was replaced.
		var shape:Null<MeshShape3d> = null;
		if (from != null && i < from.meshHandles.length && mesh.meshHandle == from.meshHandles[i]) {
			if (from.meshShapes == null)
				from.meshShapes = [];
			var shapes = from.meshShapes;
			while (shapes.length <= i)
				shapes.push(null);
			if (shapes[i] == null)
				shapes[i] = new MeshShape3d(mesh.meshHandle);
			shape = shapes[i];
		} else
			shape = new MeshShape3d(mesh.meshHandle);
		var collider = model.add(new Collider3d(shape));
		if (mesh.name != "")
			collider.name = mesh.name;
		// A skinned mesh's vertices are in its skin's space: placed by its node, at rest.
		if (data != null && i < data.meshSkinIndices.length && data.meshSkinIndices[i] >= 0 && i < data.meshTransforms.length)
			place(collider, data.meshTransforms[i]);
		return collider;
	}

	static function place(collider:Collider3d, matrix:Matrix4):Void {
		var transform = collider.transform;
		var position = new Vector3(),
			rotation = new Quaternion(),
			scale = new Vector3();
		matrix.decompose(position, rotation, scale);
		transform.position.set(position.x, position.y, position.z);
		transform.rotation.set(rotation.x, rotation.y, rotation.z, rotation.w);
		transform.scale.set(scale.x, scale.y, scale.z);
	}
}
