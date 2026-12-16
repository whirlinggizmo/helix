package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.platform.IGraphics;

/** The GPU's copies of the meshes drawn, by their resources' handles: each mesh one static buffer of interleaved vertices and one of
	indices, created at its first draw, not at its load, so a mesh that isn't drawn doesn't occupy the GPU. Each copy retains its mesh's
	bounds, by which the parts are culled. A copy is disposed when its resource is replaced (a changed model file, its handle unchanged),
	and created again at its next draw from the new mesh. A copy is disposed when its resource is released. After a lost context, every
	copy's buffers are created again at its next draw. Cribbed from helix-raylib's `MeshGpu` and helix-render's `GpuMesh`. */
@:noCompletion
@:allow(helix.gyre)
class GpuMeshes {
	// A vertex's bytes: its position (3 floats), its normal (3 floats), its texture coordinates (2 floats) and its color (4 bytes).
	static inline final VERTEX_BYTES = 36;
	// A skinned vertex's bytes in its mesh's skin buffer: its four bones and their four weights, each an unsigned 16-bit integer.
	static inline final SKIN_BYTES = 16;

	final graphics:IGraphics;
	// The copy of each mesh's handle.
	final copies = new Map<Int, MeshCopy>();

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		resources.replaceListeners.push((handle, _) -> forget(handle.toInt()));
		resources.releaseListeners.push((handle, _) -> forget(handle.toInt()));
	}

	// The copy of a mesh's handle, its bounds the resource's (Model3d.boundsOf); null for a handle that isn't a mesh's, or a mesh
	// without triangles. Its buffers are created by upload.
	function copyOf(handle:ResourceHandle<MeshData>):Null<MeshCopy> {
		var key = handle.toInt();
		var copy = copies.get(key);
		if (copy != null)
			return copy;
		var mesh = handle.resource;
		if (mesh == null || mesh.triangleCount == 0)
			return null;
		copy = new MeshCopy(mesh, Model3d.boundsOf(handle));
		copies.set(key, copy);
		return copy;
	}

	// The copy's buffers created, at its first draw.
	function upload(copy:MeshCopy):Void {
		if (copy.vertexBuffer != 0)
			return;
		var mesh = copy.mesh;
		var count = mesh.vertexCount;
		var bytes = Bytes.alloc(count * VERTEX_BYTES);
		var p = mesh.positions,
			n = mesh.normals,
			t = mesh.texCoords,
			c = mesh.colors;
		for (v in 0...count) {
			var at = v * VERTEX_BYTES;
			bytes.setFloat(at, p[v * 3]);
			bytes.setFloat(at + 4, p[v * 3 + 1]);
			bytes.setFloat(at + 8, p[v * 3 + 2]);
			bytes.setFloat(at + 12, n != null ? n[v * 3] : 0);
			bytes.setFloat(at + 16, n != null ? n[v * 3 + 1] : 0);
			bytes.setFloat(at + 20, n != null ? n[v * 3 + 2] : 0);
			bytes.setFloat(at + 24, t != null ? t[v * 2] : 0);
			bytes.setFloat(at + 28, t != null ? t[v * 2 + 1] : 0);
			for (k in 0...4)
				bytes.set(at + 32 + k, c != null ? channel(c[v * 4 + k]) : 255);
		}
		copy.vertexBuffer = graphics.createStaticBuffer(bytes, bytes.length, false);
		var indices = mesh.indices;
		var indexCount = indices != null ? indices.length : count;
		var order = Bytes.alloc(indexCount * 4);
		for (i in 0...indexCount)
			order.setInt32(i * 4, indices != null ? indices[i] : i);
		copy.indexBuffer = graphics.createStaticBuffer(order, order.length, true);
		copy.indexCount = indexCount - indexCount % 3;
	}

	// The copy of a handle disposed, created again at its next draw.
	function forget(key:Int):Void {
		var copy = copies.get(key);
		if (copy == null)
			return;
		copies.remove(key);
		if (copy.vertexBuffer != 0) {
			graphics.disposeBuffer(copy.vertexBuffer);
			graphics.disposeBuffer(copy.indexBuffer);
		}
		if (copy.skinBuffer != 0)
			graphics.disposeBuffer(copy.skinBuffer);
	}

	// After a lost context: the platform has disposed every static buffer, and each copy's are created again at its next draw.
	function restored():Void
		for (copy in copies)
			copy.vertexBuffer = copy.indexBuffer = copy.skinBuffer = 0;

	// A color channel of 0 to 1 as a byte.
	static function channel(value:Float):Int {
		var c = Math.round(value * 255);
		return c < 0 ? 0 : c > 255 ? 255 : c;
	}
}

/** A mesh's copy on the GPU: its buffers, 0 until its first draw, the count of indices drawn, its bounds, and for a skinned mesh its
	bones' and weights' buffer, each bone's box and the joints its vertices follow (the skinning's, `BonePalette`). */
@:noCompletion
@:allow(helix.gyre)
class MeshCopy {
	final mesh:MeshData;
	final bounds:Aabb3d;
	var vertexBuffer = 0;
	var indexBuffer = 0;
	var indexCount = 0;
	var skinBuffer = 0;
	var jointBoxes:Null<Array<Float>> = null;
	// A skinned mesh's joints, read at its first pose (BonePalette.classify): the joint every vertex follows at a weight of 1, or -1
	// when its vertices blend joints, and the least and the most joint a vertex is moved by (-1 without any).
	var classified = false;
	var rigidJoint = -1;
	var leastJoint = -1;
	var mostJoint = -1;

	function new(mesh:MeshData, bounds:Aabb3d) {
		this.mesh = mesh;
		this.bounds = bounds;
	}
}
