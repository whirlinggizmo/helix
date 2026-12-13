package helix.gyre;

import helix.math.Matrix4;

/** The colliders that follow a posed model's bones (`Model3d.createBoneColliders`): for each bone that moves vertices, a box fitted to
	the vertices it moves the most, in the bone's own axes, under a node that follows the bone. Linked by the call alone. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ModelSkeleton)
class BoneColliders {
	// A bone's box's least side, as a share of its largest: a box whose vertices lie in one plane is this thick.
	static inline final THINNEST = .01;

	// The colliders created for a skeleton's bones, in the bones' order; empty while its data isn't ready.
	static function create(skeleton:ModelSkeleton, minSize:Float):Array<Collider3d> {
		skeleton.refresh();
		var out:Array<Collider3d> = [];
		var data = skeleton.data, bones = skeleton.skeleton;
		if (data == null || bones == null)
			return out;
		var count = bones.bones.length;
		// Each bone's box in its own space, six numbers, and the bone's place at rest it is read through.
		var boxes = [for (_ in 0...count * 6) 0.];
		var found = [for (_ in 0...count) false];
		var rests:Array<Null<Matrix4>> = [for (_ in 0...count) null];
		var point = new helix.math.Vector3();
		for (part in 0...data.meshes.length) {
			var skinIndex = part < data.meshSkinIndices.length ? data.meshSkinIndices[part] : -1;
			var mesh = data.meshes[part];
			if (skinIndex < 0 || mesh.jointIndices == null || mesh.weights == null)
				continue;
			var skin = data.skins[skinIndex];
			var joints = mesh.jointIndices,
				weights = mesh.weights,
				positions = mesh.positions;
			for (v in 0...mesh.vertexCount) {
				// The joint that moves the vertex the most, the first of equals.
				var joint = -1, most = 0.;
				for (k in 0...4)
					if (weights[v * 4 + k] > most) {
						most = weights[v * 4 + k];
						joint = joints[v * 4 + k];
					}
				if (joint < 0 || joint >= skin.boneIndices.length)
					continue;
				var bone = skin.boneIndices[joint];
				if (bone < 0 || bone >= count)
					continue;
				skin.inverseBinds[joint].transformPoint(positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2], point);
				if (rests[bone] == null)
					rests[bone] = skin.inverseBinds[joint].invert();
				var at = bone * 6;
				if (!found[bone]) {
					found[bone] = true;
					boxes[at] = boxes[at + 3] = point.x;
					boxes[at + 1] = boxes[at + 4] = point.y;
					boxes[at + 2] = boxes[at + 5] = point.z;
					continue;
				}
				boxes[at] = Math.min(boxes[at], point.x);
				boxes[at + 1] = Math.min(boxes[at + 1], point.y);
				boxes[at + 2] = Math.min(boxes[at + 2], point.z);
				boxes[at + 3] = Math.max(boxes[at + 3], point.x);
				boxes[at + 4] = Math.max(boxes[at + 4], point.y);
				boxes[at + 5] = Math.max(boxes[at + 5], point.z);
			}
		}
		for (bone in 0...count) {
			var rest = rests[bone];
			if (!found[bone] || rest == null)
				continue;
			var at = bone * 6;
			// Each side in the model's units, the bone's own scale at rest applied: at least minSize, and a side without a size a share of
			// the largest.
			var scales = [
				Math.sqrt(rest.m0 * rest.m0 + rest.m1 * rest.m1 + rest.m2 * rest.m2),
				Math.sqrt(rest.m4 * rest.m4 + rest.m5 * rest.m5 + rest.m6 * rest.m6),
				Math.sqrt(rest.m8 * rest.m8 + rest.m9 * rest.m9 + rest.m10 * rest.m10)
			];
			var sides = [for (a in 0...3) (boxes[at + 3 + a] - boxes[at + a]) * scales[a]];
			var largest = Math.max(sides[0], Math.max(sides[1], sides[2]));
			if (!(largest > 0) && !(minSize > 0))
				continue;
			for (a in 0...3) {
				var side = Math.max(sides[a], Math.max(largest * THINNEST, minSize > 0 ? minSize : 0));
				sides[a] = scales[a] > 0 ? side / scales[a] : 0;
			}
			var node = skeleton.createBoneNode(bones.bones[bone].name);
			if (node == null)
				continue;
			var collider = node.add(new Collider3d(new BoxShape(sides[0], sides[1], sides[2])));
			collider.name = bones.bones[bone].name;
			collider.transform.position.set((boxes[at] + boxes[at + 3]) / 2, (boxes[at + 1] + boxes[at + 4]) / 2, (boxes[at + 2] + boxes[at + 5]) / 2);
			out.push(collider);
		}
		return out;
	}
}
