package helix.gyre;

import helix.formats.gltf.GltfExtras;
import helix.geometry.MeshData;
import helix.geometry.Skeleton3d;
import helix.geometry.Skin3d;
import helix.gyre.renderer.ModelPass;
import helix.log.Log;
import helix.math.Matrix4;
import helix.services.models.ModelData;

/** The models `Model3d.fromModels` merges, retained until every one's data is ready, then merged into one model's data: each mesh placed
	and bound to the skeleton's bones, then merged with those whose material is the same but for its color, which is multiplied into the
	vertices' colors. Linked by the first `fromModels`. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Resources)
class ModelMerge {
	// The new model, its data merged at once when every model's is ready, or at the first poll after they are.
	static function start(models:Array<Model3d>, skeleton:Null<Model3d>):Model3d {
		var merge = new ModelMerge(models, skeleton);
		var model = new Model3d();
		if (skeleton != null)
			model.transform.copyFrom(skeleton.transform);
		var registry = merge.registry;
		if (registry == null)
			return model;
		var entry = new ResourceEntry(null, null, (delivered, failed) -> merge.wait(delivered, failed), data -> ModelParts.unregister(registry, data));
		registry.add(entry);
		model.modelHandle = new ResourceHandle(entry.handle);
		return model;
	}

	final pieces:Array<MergePiece> = [];
	// The model whose skeleton is the merged one's, or null; retained whether or not it is one of the pieces.
	final skeleton:Null<MergePiece>;
	// The registry of the pieces' data, or null when they don't have any.
	var registry:Null<Resources> = null;

	function new(models:Array<Model3d>, skeleton:Null<Model3d>) {
		for (model in models)
			if (model.disposed)
				throw 'gyre: Model3d.fromModels: a model is disposed';
		if (skeleton != null && skeleton.disposed)
			throw 'gyre: Model3d.fromModels: the skeleton\'s model is disposed';
		for (model in models)
			pieces.push(new MergePiece(model));
		this.skeleton = skeleton == null ? null : new MergePiece(skeleton);
		for (piece in pieces)
			if (registry == null)
				registry = piece.registry();
		if (registry == null)
			release();
	}

	// Merges once every model's data is ready, now or at a later poll; returns what stops the wait.
	function wait(delivered:Any->Void, failed:String->Void):Void->Void {
		var finished = false;
		var check:Void->Void = null;
		function end():Void {
			finished = true;
			registry.waiting.remove(check);
			release();
		}
		check = () -> {
			if (finished)
				return;
			var all = skeleton == null ? pieces : pieces.concat([skeleton]);
			for (piece in all)
				if (piece.failed()) {
					end();
					failed("Model3d.fromModels: a model's data failed to load");
					return;
				}
			for (piece in all)
				if (!piece.ready())
					return;
			var data = merged();
			end();
			delivered(data);
		};
		check();
		if (!finished)
			registry.waiting.push(check);
		return () -> if (!finished) end();
	}

	// The pieces' uses of their data and materials ended.
	function release():Void {
		for (piece in pieces)
			piece.release();
		if (skeleton != null)
			skeleton.release();
	}

	// The bones the merged meshes follow: the skeleton, each bone's place at rest, its inverse bind, and those followed so far, each one's
	// index in the merged skin by its index in the skeleton (-1 for one that isn't).
	var target:Null<Skeleton3d> = null;
	var targetWorlds:Array<Matrix4>;
	var targetBinds:Array<Null<Matrix4>>;
	var joints:Array<Int>;
	final jointBones:Array<Int> = [];

	// The pieces' data merged into one, registered.
	function merged():ModelData {
		var source = skeleton == null ? null : skeleton.data();
		target = source == null ? null : source.skeleton;
		if (target != null) {
			targetWorlds = target.computeWorld(target.computeRestPose());
			targetBinds = [for (_ in target.bones) null];
			for (skin in source.skins)
				for (j => bone in skin.boneIndices)
					if (targetBinds[bone] == null)
						targetBinds[bone] = skin.inverseBinds[j];
			for (i in 0...targetBinds.length)
				if (targetBinds[i] == null)
					targetBinds[i] = inverseOf(targetWorlds[i]);
			joints = [for (_ in target.bones) -1];
		} else
			for (piece in pieces)
				if (piece.data() != null && piece.data().skins.length > 0) {
					Log.warn(skeleton == null ? "Model3d.fromModels: a model with a skeleton is merged in its bind pose, as a skeleton wasn't passed" : "Model3d.fromModels: the skeleton's model doesn't have a skeleton, so the models are merged in their bind pose",
						"gyre");
					break;
				}
		var origin = skeleton == null ? null : inverseOf(skeleton.place);
		// Whether each mesh has a collider is retained: by the files' marks, or by marking those that have one when some don't.
		var marks = false;
		for (piece in pieces)
			for (part in piece.parts())
				marks = marks || part.marked;
		var groups:Array<MergeGroup> = [];
		for (piece in pieces) {
			var place = origin == null ? piece.place : Matrix4.compose(piece.place, origin);
			var bones = target == null
				|| piece.data() == null
				|| piece.data().skeleton == null ? null : new PieceBones(piece.data().skeleton, target, targetWorlds);
			for (part in piece.parts()) {
				var mesh = part.mesh;
				if (mesh == null || mesh.vertexCount == 0 || part.material == null)
					continue;
				var skinned = bones != null && part.skin != null && mesh.jointIndices != null && mesh.weights != null;
				var held = !skinned && bones != null && part.bone >= 0;
				mesh = skinned ? bind(mesh, part.skin, bones) : held ? hold(mesh, part.bone, bones) : placed(mesh, place);
				var group:Null<MergeGroup> = null;
				if (part.drawn)
					for (g in groups)
						if (g.lead.drawn
							&& g.follows == (skinned || held)
							&& g.lead.collides == part.collides
							&& sameButColor(g.lead.material, part.material)) {
							group = g;
							break;
						}
				if (group == null)
					groups.push(group = new MergeGroup(part, skinned || held));
				group.add(mesh, part.material.color, piece.tint);
			}
		}
		var skins = jointBones.length == 0 ? [] : [new Skin3d("", jointBones, [for (bone in jointBones) targetBinds[bone]])];
		var materials = [];
		var data = @:privateAccess new ModelData("", [
			for (group in groups) {
				var material = group.lead.material.copy();
				materials.push(material);
				group.merge(material);
			}
		],
			[for (_ in groups) -1], [for (group in groups) group.follows ? 0 : -1], [for (_ in groups) -1], [for (_ in groups) new Matrix4()],
			[for (_ in groups) -1], [for (group in groups) group.lead.nameOf(marks)], [for (_ in groups) ""], [for (group in groups) group.lead.extrasOf()],
			[for (_ in groups) GltfExtras.empty], [], target, skins, source == null ? [] : source.animations, [], []);
		ModelParts.registerMerged(registry, data, materials);
		return data;
	}

	// The index in the merged skin of a bone of the skeleton, added when it is first followed.
	function jointOf(bone:Int):Int {
		if (joints[bone] < 0) {
			joints[bone] = jointBones.length;
			jointBones.push(bone);
		}
		return joints[bone];
	}

	// A skinned mesh bound to the skeleton's bones: each joint's vertices moved from where its skin binds them to where the skeleton's
	// bone binds the same place, and its joints numbered in the merged skin.
	function bind(mesh:MeshData, skin:Skin3d, bones:PieceBones):MeshData {
		var moves = [], numbers = [], moved = false;
		// Only the joints the mesh follows are the merged skin's.
		var used = [for (_ in skin.boneIndices) false];
		for (i in 0...mesh.jointIndices.length)
			if (mesh.weights[i] != 0 && mesh.jointIndices[i] < used.length)
				used[mesh.jointIndices[i]] = true;
		for (j => bone in skin.boneIndices) {
			if (!used[j]) {
				moves.push(new Matrix4());
				numbers.push(-1);
				continue;
			}
			var to = bones.targets[bone];
			var move = Matrix4.compose(Matrix4.compose(skin.inverseBinds[j], bones.moves[bone]), inverseOf(targetBinds[to]));
			moved = moved || !isIdentity(move);
			moves.push(move);
			numbers.push(jointOf(to));
		}
		return (moved ? mesh.computeSkinned(moves) : mesh).remapJointIndices(numbers);
	}

	// A mesh its file places under a bone, following that bone alone.
	function hold(mesh:MeshData, bone:Int, bones:PieceBones):MeshData {
		var to = bones.targets[bone];
		// Its vertices are in the model at rest: undone at the bone's rest, they are in the bone's space.
		var move = Matrix4.compose(Matrix4.compose(inverseOf(bones.worlds[bone]), bones.moves[bone]), inverseOf(targetBinds[to]));
		var held = mesh.transform(move);
		var joint = jointOf(to);
		held.jointIndices = [];
		held.weights = [];
		for (_ in 0...held.vertexCount)
			for (k in 0...4) {
				held.jointIndices.push(k == 0 ? joint : 0);
				held.weights.push(k == 0 ? 1. : 0.);
			}
		return held;
	}

	// A mesh placed by a matrix, without joints.
	static function placed(mesh:MeshData, place:Matrix4):MeshData {
		var out = mesh.transform(place);
		out.jointIndices = null;
		out.weights = null;
		return out;
	}

	static function inverseOf(matrix:Matrix4):Matrix4 {
		var inverse = matrix.invert();
		return inverse == null ? new Matrix4() : inverse;
	}

	static function isIdentity(matrix:Matrix4):Bool {
		var m = matrix.toArray();
		for (i in 0...16)
			if (Math.abs(m[i] - (i % 5 == 0 ? 1 : 0)) > 1e-5)
				return false;
		return true;
	}

	// Whether two materials are drawn alike but for their color. One with a surface shader is only itself.
	static function sameButColor(a:Material3d, b:Material3d):Bool
		return a == b
			|| a.shaderHandle == ResourceHandle.none
			&& b.shaderHandle == ResourceHandle.none
			&& a.lit == b.lit
			&& a.metallic == b.metallic
			&& a.roughness == b.roughness
			&& a.emissive == b.emissive
			&& a.emissiveIntensity == b.emissiveIntensity
			&& (a.blendState > 0 ? a.blendState : 0) == (b.blendState > 0 ? b.blendState : 0)
				&& a.imageHandle == b.imageHandle
				&& a.fileImageHandle == b.fileImageHandle
				&& a.fileImageFailed == b.fileImageFailed
				&& a.metallicRoughnessImageHandle == b.metallicRoughnessImageHandle
				&& a.fileMetallicRoughnessHandle == b.fileMetallicRoughnessHandle
				&& a.normalImageHandle == b.normalImageHandle
				&& a.fileNormalHandle == b.fileNormalHandle
				&& a.normalScale == b.normalScale
				&& a.occlusionImageHandle == b.occlusionImageHandle
				&& a.fileOcclusionHandle == b.fileOcclusionHandle
				&& a.occlusionStrength == b.occlusionStrength
				&& a.emissiveImageHandle == b.emissiveImageHandle
				&& a.fileEmissiveHandle == b.fileEmissiveHandle
				&& (a.extras == b.extras || a.extras.names.length == 0 && b.extras.names.length == 0);
}

/** A model being merged: its data, its transform, its tint and its meshes as they were at the call, retained until released. */
@:noCompletion
@:allow(helix.gyre)
class MergePiece {
	final place:Matrix4;
	final tint:Int;
	final modelHandle:ResourceHandle<ModelData>;
	// The material drawn in place of every mesh's own, or ResourceHandle.none.
	final materialHandle:ResourceHandle<Material3d>;
	// The model's meshes at the call, or null while its data loads: then the data's.
	final meshHandles:Null<Array<ResourceHandle<MeshData>>>;
	final materialHandles:Array<ResourceHandle<Material3d>> = [];
	final visible:Array<Bool> = [];
	var read:Null<Array<MergePart>> = null;

	function new(model:Model3d) {
		place = model.transform.toMatrix();
		tint = model.tint;
		modelHandle = model.modelHandle;
		materialHandle = model.materialHandle;
		var meshes = model.meshes;
		meshHandles = modelHandle != ResourceHandle.none && !modelHandle.ready ? null : [for (mesh in meshes) mesh.meshHandle];
		if (meshHandles != null)
			for (mesh in meshes) {
				materialHandles.push(mesh.materialHandle);
				visible.push(mesh.visible);
			}
		Resources.beginObjectUse(modelHandle);
		Resources.beginObjectUse(materialHandle);
		if (meshHandles != null)
			for (i in 0...meshHandles.length) {
				Resources.beginObjectUse(meshHandles[i]);
				Resources.beginObjectUse(materialHandles[i]);
			}
	}

	function registry():Null<Resources> {
		var entry = ResourceTable.entryOf(modelHandle.toInt());
		if (entry == null && meshHandles != null && meshHandles.length > 0)
			entry = ResourceTable.entryOf(meshHandles[0].toInt());
		return entry == null ? null : entry.registry;
	}

	function ready():Bool
		return modelHandle == ResourceHandle.none || modelHandle.ready;

	function failed():Bool
		return modelHandle != ResourceHandle.none && modelHandle.failed;

	function data():Null<ModelData>
		return modelHandle == ResourceHandle.none ? null : modelHandle.resource;

	// The meshes merged, but for those the application hid.
	function parts():Array<MergePart> {
		if (read != null)
			return read;
		read = [];
		var data = data();
		var from = ModelParts.of(data);
		var count = meshHandles != null ? meshHandles.length : from == null ? 0 : from.meshHandles.length;
		for (i in 0...count) {
			var drawnByFile = from == null || from.isDrawn(i);
			var drawn = meshHandles != null ? visible[i] : drawnByFile;
			if (!drawn && drawnByFile)
				continue;
			var part = new MergePart();
			var material = materialHandle != ResourceHandle.none ? materialHandle : meshHandles != null ? materialHandles[i] : from.partMaterials[i];
			part.mesh = (meshHandles != null ? meshHandles[i] : from.meshHandles[i]).resource;
			part.material = material == ResourceHandle.none ? null : material.resource;
			part.drawn = drawn;
			part.drawnByFile = drawnByFile;
			if (from != null) {
				part.name = from.partName(i);
				part.extras = from.partExtras(i);
				part.collides = from.anyCollider() ? from.isCollider(i) : !from.isNavMesh(i);
				part.marked = from.anyCollider();
				part.marksCollider = from.isCollider(i);
				if (i < data.meshSkinIndices.length) {
					part.skin = data.meshSkinIndices[i] >= 0 ? data.skins[data.meshSkinIndices[i]] : null;
					part.bone = data.meshBoneIndices[i];
				}
			}
			read.push(part);
		}
		return read;
	}

	function release():Void {
		Resources.endObjectUse(modelHandle);
		Resources.endObjectUse(materialHandle);
		if (meshHandles != null)
			for (i in 0...meshHandles.length) {
				Resources.endObjectUse(meshHandles[i]);
				Resources.endObjectUse(materialHandles[i]);
			}
	}
}

/** One mesh being merged: its data and material, the skin or the bone it follows in its own model, and what its file marks it as. */
@:noCompletion
@:allow(helix.gyre)
class MergePart {
	var mesh:Null<MeshData> = null;
	var material:Null<Material3d> = null;
	var skin:Null<Skin3d> = null;
	var bone = -1;
	var name = "";
	var extras:GltfExtras = GltfExtras.empty;
	// Whether it is drawn, and whether its file's marks leave it drawn.
	var drawn = true;
	var drawnByFile = true;
	// Whether it has a mesh collider, whether its file marks any mesh as one, and whether it marks this one.
	var collides = true;
	var marked = false;
	var marksCollider = false;

	function new() {}

	// The merged mesh's name: the part's, or empty when its ending would hide a mesh that is drawn, ending in -col when only the
	// marked meshes have colliders and this one, which has, isn't marked.
	function nameOf(marks:Bool):String {
		var kept = drawn && !drawnByFile ? "" : name;
		return marks && collides && (!marksCollider || kept != name) ? '$kept-col' : kept;
	}

	function extrasOf():GltfExtras
		return drawn && !drawnByFile ? GltfExtras.empty : extras;
}

/** A model's bones matched to the skeleton's: for each, the skeleton's bone of its name or of its nearest parent's that has one, or the
	skeleton's first bone, and what moves a place in the bone's space to the matched bone's. */
@:noCompletion
@:allow(helix.gyre)
class PieceBones {
	final targets:Array<Int> = [];
	final moves:Array<Matrix4> = [];
	// Each bone's place in its model at rest.
	final worlds:Array<Matrix4>;

	function new(skeleton:Skeleton3d, target:Skeleton3d, targetWorlds:Array<Matrix4>) {
		worlds = skeleton.computeWorld(skeleton.computeRestPose());
		var bones = skeleton.bones;
		for (i in 0...bones.length) {
			var at = i, found = -1;
			while (at >= 0) {
				found = target.findBone(bones[at].name);
				if (found >= 0)
					break;
				at = bones[at].parentIndex;
			}
			if (at == i)
				moves.push(new Matrix4());
			else
				moves.push(Matrix4.compose(worlds[i], ModelMerge.inverseOf(found >= 0 ? worlds[at] : targetWorlds[0])));
			targets.push(found >= 0 ? found : 0);
		}
	}
}

/** Meshes merged into one: those whose materials differ only in color, and each one's color in linear light. */
@:noCompletion
@:allow(helix.gyre)
class MergeGroup {
	// The first mesh, whose material and marks the merged one has; and whether the meshes follow bones.
	final lead:MergePart;
	final follows:Bool;
	final meshes:Array<MeshData> = [];
	final colors:Array<Array<Float>> = [];

	function new(lead:MergePart, follows:Bool) {
		this.lead = lead;
		this.follows = follows;
	}

	function add(mesh:MeshData, color:Int, tint:Int):Void {
		meshes.push(mesh);
		colors.push([
			ModelPass.linear((color >> 16) & 0xff) * ModelPass.linear((tint >> 16) & 0xff),
			ModelPass.linear((color >> 8) & 0xff) * ModelPass.linear((tint >> 8) & 0xff),
			ModelPass.linear(color & 0xff) * ModelPass.linear(tint & 0xff),
			(color >>> 24) / 255 * ((tint >>> 24) / 255)
		]);
	}

	// The meshes merged. The material's color is the greatest of each channel, and the vertices' colors what each mesh's is of it, so the
	// 8 bits of a vertex's color span the meshes' own range.
	function merge(material:Material3d):MeshData {
		var most = [0., 0, 0, 0];
		for (color in colors)
			for (k in 0...4)
				most[k] = Math.max(most[k], color[k]);
		var red = ModelParts.encoded(most[0]),
			green = ModelParts.encoded(most[1]),
			blue = ModelParts.encoded(most[2]),
			alpha = ModelParts.channel(most[3]);
		material.color = alpha << 24 | red << 16 | green << 8 | blue;
		var written = [
			ModelPass.linear(red),
			ModelPass.linear(green),
			ModelPass.linear(blue),
			alpha / 255
		];
		return MeshData.merge([
			for (i => mesh in meshes)
				colored(mesh, [for (k in 0...4) written[k] > 0 ? colors[i][k] / written[k] : 1])
		]);
	}

	// A mesh with its colors multiplied by a color, or itself for white.
	static function colored(mesh:MeshData, color:Array<Float>):MeshData {
		if (Math.abs(color[0] - 1) + Math.abs(color[1] - 1) + Math.abs(color[2] - 1) + Math.abs(color[3] - 1) < 1e-9)
			return mesh;
		var out = new MeshData();
		out.positions = mesh.positions;
		out.normals = mesh.normals;
		out.texCoords = mesh.texCoords;
		out.tangents = mesh.tangents;
		out.indices = mesh.indices;
		out.jointIndices = mesh.jointIndices;
		out.weights = mesh.weights;
		var from = mesh.colors;
		out.colors = [
			for (i in 0...mesh.vertexCount * 4)
				from == null ? color[i & 3] : from[i] * color[i & 3]
		];
		return out;
	}
}
