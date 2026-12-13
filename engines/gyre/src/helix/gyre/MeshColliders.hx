package helix.gyre;

import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Vector3;

/** The colliders of a model's parts' triangles (`Model3d.createMeshColliders`), of the parts a file marks as colliders when it marks
	any (ModelParts.isCollider), nav meshes left out. Linked by the call alone. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ModelParts)
class MeshColliders {
	// The colliders of a model's parts: of the marked parts when any is, or of each part.
	static function create(model:Model3d):Array<Collider3d> {
		var out:Array<Collider3d> = [];
		var parts = model.parts;
		var data = model.modelDataHandle != ResourceHandle.none ? model.modelDataHandle.resource : null;
		var from = data != null ? ModelParts.of(data) : null;
		var marks = [
			for (i in 0...parts.length)
				from != null && from.isCollider(i)
		];
		var marked = marks.indexOf(true) >= 0;
		if (from != null && from.meshShapes == null)
			from.meshShapes = [];
		for (i in 0...parts.length) {
			if (marked && !marks[i] || from != null && from.isNavMesh(i))
				continue;
			var part = parts[i];
			// The data's shape of the mesh, shared with the other models of the data, unless the part's mesh was replaced.
			var shape:Null<MeshShape3d> = null;
			if (from != null && i < from.meshHandles.length && part.meshHandle == from.meshHandles[i]) {
				var shapes = from.meshShapes;
				while (shapes.length <= i)
					shapes.push(null);
				if (shapes[i] == null)
					shapes[i] = new MeshShape3d(part.meshHandle);
				shape = shapes[i];
			} else
				shape = new MeshShape3d(part.meshHandle);
			var collider = model.add(new Collider3d(shape));
			if (part.name != "")
				collider.name = part.name;
			// A skinned part's vertices are in its skin's space: placed by its node, at rest.
			if (data != null && i < data.meshSkinIndices.length && data.meshSkinIndices[i] >= 0 && i < data.meshTransforms.length)
				place(collider, data.meshTransforms[i]);
			out.push(collider);
		}
		return out;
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
