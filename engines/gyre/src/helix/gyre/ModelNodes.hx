package helix.gyre;

import helix.gyre.renderer.SceneWalk;
import helix.math.Matrix4;
import helix.services.models.ModelData;

/** The nodes created for a model's file's nodes (`Model3d.findFileNode`), and the places of the meshes they move.

	A node is created with those above it in the file, each at its rest: under the model, or under a node that follows the bone it is
	below. A mesh is moved by the nearest created node that it is under or is, whose rest place is undone and its place now applied, as a
	mesh's vertices have their node's rest place in them. The nodes between them that weren't created are at rest. When the model's
	data changes, the nodes are matched to the new data's by name. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Model3d)
@:access(helix.gyre.ModelSkeleton)
@:access(helix.gyre.renderer.SceneWalk)
class ModelNodes extends MeshPlacer {
	final model:Model3d;
	// The data the nodes are matched to, null until it is ready.
	var data:Null<ModelData> = null;
	// The nodes created, each one's name in the file, its index in the data's nodes (-1 when the data doesn't have it), and the inverse
	// of its rest place in the model.
	final nodes:Array<Node3d> = [];
	final names:Array<String> = [];
	final indices:Array<Int> = [];
	final restInverses:Array<Matrix4> = [];
	// The created node that moves each of the data's meshes, by its index in nodes; -1 for a mesh that isn't moved by one.
	final movers:Array<Int> = [];
	// Each moved mesh's world matrix.
	final worlds:Array<Matrix4> = [];

	function new(model:Model3d) {
		super();
		this.model = model;
	}

	// The node of a file's node by its name, created at the first call; null for a bone and without the node or the data.
	function find(name:String):Null<Node3d> {
		refresh();
		if (data == null || name == "")
			return null;
		for (index => node in data.nodes)
			if (node.name == name)
				return node.boneIndex >= 0 ? null : create(index);
		return null;
	}

	function create(index:Int):Node3d {
		for (i => made in indices)
			if (made == index && !nodes[i].disposed)
				return nodes[i];
		var from = data.nodes[index];
		var above:Node3d = model;
		if (from.parentIndex >= 0) {
			var bone = data.nodes[from.parentIndex].boneIndex;
			above = bone >= 0 ? boneNode(bone) : create(from.parentIndex);
		}
		var node = above.add(new Node3d());
		node.name = from.name;
		node.transform.copyFrom(from.rest);
		nodes.push(node);
		names.push(from.name);
		indices.push(index);
		restInverses.push(restInverse(index));
		match();
		return node;
	}

	// The node that follows a bone, shared by the file's nodes under it.
	final boneNodes = new Map<Int, Node3d>();

	function boneNode(bone:Int):Node3d {
		var node = boneNodes.get(bone);
		if (node == null || node.disposed) {
			node = model.useSkeleton().followBone(bone);
			boneNodes.set(bone, node);
		}
		return node;
	}

	// The inverse of a file's node's rest place in the model, or the identity for a place without one (a scale of 0).
	function restInverse(index:Int):Matrix4 {
		var rest = new Matrix4(), above = new Matrix4();
		while (index >= 0) {
			var node = data.nodes[index];
			Matrix4.compose(rest, node.rest.toMatrix(above), rest);
			index = node.parentIndex;
		}
		var inverse = new Matrix4();
		return rest.invert(inverse) == null ? inverse.makeIdentity() : inverse;
	}

	// The nodes matched to the model's data when it changed, and those disposed forgotten.
	function refresh():Void {
		var handle = model.modelHandle;
		var next:Null<ModelData> = handle == ResourceHandle.none || !handle.ready ? null : handle.resource;
		var changed = next != data;
		if (changed) {
			data = next;
			boneNodes.clear();
		}
		var i = nodes.length;
		while (i-- > 0)
			if (nodes[i].disposed) {
				nodes.splice(i, 1);
				names.splice(i, 1);
				indices.splice(i, 1);
				restInverses.splice(i, 1);
				changed = true;
			}
		if (!changed)
			return;
		if (data != null)
			for (i in 0...nodes.length) {
				var index = indices[i] = indexOf(names[i], indices[i]);
				if (index >= 0)
					restInverses[i] = restInverse(index);
			}
		match();
	}

	// The index in the data of a node of a name that isn't a bone: the one it had when its name is still that, or the first of its name.
	// -1 without one.
	function indexOf(name:String, before:Int):Int {
		var all = data.nodes;
		if (before >= 0 && before < all.length && all[before].name == name && all[before].boneIndex < 0)
			return before;
		if (name != "")
			for (index => node in all)
				if (node.name == name && node.boneIndex < 0)
					return index;
		return -1;
	}

	// The node that moves each mesh found: the nearest created one from the mesh's node up, below any bone. A skinned mesh is moved by its
	// bones.
	function match():Void {
		movers.resize(0);
		if (data == null)
			return;
		for (mesh in 0...data.meshes.length) {
			var mover = -1;
			var index = data.meshSkinIndices[mesh] >= 0 ? -1 : data.meshNodeIndices[mesh];
			while (index >= 0 && mover < 0 && data.nodes[index].boneIndex < 0) {
				mover = indices.indexOf(index);
				index = data.nodes[index].parentIndex;
			}
			movers.push(mover);
			while (worlds.length < movers.length)
				worlds.push(new Matrix4());
		}
	}

	override function place(index:Int, world:Matrix4, drawn:Bool):Null<Matrix4> {
		refresh();
		var mover = index < movers.length ? movers[index] : -1;
		if (mover < 0)
			return world;
		var node = nodes[mover];
		// A node hidden, or under one, or removed from the scene hides its meshes.
		var above = node;
		while (above != model) {
			if (!above.visible)
				return null;
			if (above.parent == null) {
				if (above.rootOf == null)
					return null;
				break;
			}
			above = above.parent;
		}
		var out = worlds[index];
		if (drawn)
			SceneWalk.drawnWorld(node, SceneWalk.fraction, out);
		else
			node.computeWorld(out);
		return Matrix4.compose(restInverses[mover], out, out);
	}
}
