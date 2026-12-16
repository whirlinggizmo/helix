package helix.render;

import helix.math.MathTools;
import helix.geometry.MeshData;
import helix.geometry.Aabb3d;
import helix.math.Matrix4;

/** Represents a mesh on the GPU: its vertices and indices, uploaded once and drawn as often as required (`Batch3d.drawMesh`).

	`Renderer.createMesh` creates one from helix-geometry's `MeshData`, and `Renderer.createModel` one for each of a model's meshes. The
	application frees it with `dispose`. It retains its positions on the CPU, and a skinned mesh its joints and weights, for
	`computeBounds`; for a skinned mesh it also records each joint's box of the vertices it moves, which `Batch3d` culls by. */
class GpuMesh {
	/** Gets the number of vertices. */
	public var vertexCount(default, null):Int;

	/** Gets the number of triangles. */
	public var triangleCount(default, null):Int;

	/** Gets the box around its positions as uploaded, in the mesh's own units (a skinned mesh's in its bind pose). */
	public final bounds = new Aabb3d();

	/** Gets a value indicating whether it has joints and weights, so it is drawn skinned when a skin's matrices are provided. */
	public var hasJoints(default, null):Bool;

	/** Gets the number of its morph targets: 0 when it doesn't have any. */
	public var morphTargetCount(default, null):Int;

	@:allow(helix.render)
	function new() {}

	/** Replaces its vertices and indices with a mesh's, for the draws after it.

		Draws already recorded this frame draw what it contained before. A mesh created `updatedOften` (`Renderer.createMesh`) is
		replaced in place; another is uploaded again.
		@param mesh  The mesh. It may have other arrays and another vertex count than before.
		@throws String  A mesh without positions, or a disposed one. */
	public function update(mesh:MeshData):Void {
		if (disposed)
			throw "helix-render: update of a disposed mesh";
		var old = [buffer, indexBuffer, edgeBuffer];
		var r = renderer;
		upload(mesh);
		r.release(() -> {
			for (b in old)
				if (b != 0)
					r.graphics.disposeBuffer(b);
		});
	}

	/** Returns the box around the mesh as drawn: its vertices posed by a skin's matrices when provided, on the CPU, then placed by a transform.

		It is exact where the box culling uses may be larger, so it suits framing a camera and picking. It processes every vertex, so it
		is for now and then, not every mesh every frame.
		@param transform  The mesh's place in the world.
		@param skinning  Optional. Its skin's matrices, as `Batch3d.drawMesh` accepts them; the mesh as uploaded when omitted.
		@param morphWeights  Optional. Its morph targets' weights, as `Batch3d.drawMesh` accepts them; the mesh isn't morphed when
			omitted.
		@param out  Optional. Set to the box; a new one when omitted.
		@return  The box, in world units.
		@throws String  A disposed mesh. */
	public function computeBounds(transform:Matrix4, ?skinning:Array<Matrix4>, ?morphWeights:Array<Float>, ?out:Aabb3d):Aabb3d {
		if (disposed)
			throw "helix-render: computeBounds of a disposed mesh";
		if (morphWeights != null && morphWeights.length > 0)
			throw "helix-render: GpuMesh.computeBounds with morph weights is not yet built (stage 7, morph targets)";
		if (out == null)
			out = new Aabb3d();
		out.makeEmpty();
		var m = transform, p = positions;
		for (v in 0...vertexCount) {
			var x = p[v * 3], y = p[v * 3 + 1], z = p[v * 3 + 2];
			if (skinning != null && joints != null) {
				var sx = 0., sy = 0., sz = 0.;
				for (k in 0...4) {
					var w = weights[v * 4 + k];
					if (w == 0)
						continue;
					var j = joints[v * 4 + k];
					if (j >= skinning.length)
						continue;
					var s = skinning[j];
					sx += w * (s.m0 * x + s.m4 * y + s.m8 * z + s.m12);
					sy += w * (s.m1 * x + s.m5 * y + s.m9 * z + s.m13);
					sz += w * (s.m2 * x + s.m6 * y + s.m10 * z + s.m14);
				}
				x = sx;
				y = sy;
				z = sz;
			}
			out.expand(m.m0 * x + m.m4 * y + m.m8 * z + m.m12, m.m1 * x + m.m5 * y + m.m9 * z + m.m13, m.m2 * x + m.m6 * y + m.m10 * z + m.m14);
		}
		return out;
	}

	/** Frees its buffers on the GPU, after the frame being recorded when it contains a draw of it. A second call doesn't do anything. */
	public function dispose():Void {
		if (disposed)
			return;
		disposed = true;
		var r = renderer, held = [buffer, indexBuffer, edgeBuffer];
		buffer = indexBuffer = edgeBuffer = 0;
		if (r != null) {
			r.forget(this);
			r.release(() -> {
				for (b in held)
					if (b != 0)
						r.graphics.disposeBuffer(b);
			});
		}
	}

	// The renderer, its buffers, its records' layout, and what it retains on the CPU: positions, joints and weights, indices, each
	// joint's box of the vertices it moves.
	@:allow(helix.render)
	var renderer:Null<Renderer> = null;

	@:allow(helix.render)
	var disposed = false;

	@:allow(helix.render)
	var buffer = 0;

	@:allow(helix.render)
	var indexBuffer = 0;

	@:allow(helix.render)
	var edgeBuffer = 0;

	@:allow(helix.render)
	var edgeCount = 0;

	@:allow(helix.render)
	var layout:Null<helix.services.shaders.ShaderVertexLayout> = null;

	var positions:Array<Float> = [];
	var joints:Null<Array<Int>> = null;
	var weights:Null<Array<Float>> = null;
	var indices:Null<Array<Int>> = null;

	@:allow(helix.render)
	final jointBoxes:Array<Aabb3d> = [];

	static final layouts = new Map<Int, helix.services.shaders.ShaderVertexLayout>();

	// The bytes of a copy's record in the instance buffer: its matrix, then its color.
	@:allow(helix.render)
	static inline final INSTANCE_STRIDE = 68;

	@:allow(helix.render)
	var indexed(get, never):Bool;

	inline function get_indexed():Bool
		return indexBuffer != 0;

	// Each attribute's place and format in a record, in order: position, normal, texture coordinates, second ones, tangent, color, joints,
	// weights.
	static final NAMES = [
		"vertexPosition",
		"vertexNormal",
		"vertexTexCoord",
		"vertexTexCoord2",
		"vertexTangent",
		"vertexColor",
		"vertexJoints",
		"vertexWeights"
	];
	static final SIZES = [12, 12, 8, 8, 16, 4, 8, 4];
	static final FORMATS:Array<helix.platform.VertexFormat> = [Float3, Float3, Float2, Float2, Float4, UByte4Norm, Half4, UByte4Norm];

	// The layout of records containing the attributes a set of bits names, and the instance buffer beside it; the same object for the
	// same set.
	static function layoutOf(bits:Int):helix.services.shaders.ShaderVertexLayout {
		var found = layouts.get(bits);
		if (found != null)
			return found;
		var placements:Array<helix.services.shaders.ShaderVertexPlacement> = [], offset = 0;
		for (i in 0...NAMES.length)
			if (bits & 1 << i != 0) {
				placements.push({
					name: NAMES[i],
					offset: offset,
					format: FORMATS[i],
					optional: i > 0
				});
				offset += SIZES[i];
			}
		found = new helix.services.shaders.ShaderVertexLayout([
			{stride: offset, placements: placements},
			{
				stride: INSTANCE_STRIDE,
				instanced: true,
				placements: [
					{name: "instanceModel", offset: 0, optional: true},
					{
						name: "instanceColor",
						offset: 64,
						format: UByte4Norm,
						optional: true
					}
				]
			}
		], Renderer.unfedAttributes);
		layouts.set(bits, found);
		return found;
	}

	// A float as a half float's bits.
	static function half(value:Float):Int {
		if (value == 0 || !Math.isFinite(value))
			return value == 0 ? 0 : 0x7c00;
		var sign = value < 0 ? 0x8000 : 0, v = Math.abs(value), e = 0;
		while (v >= 2) {
			v /= 2;
			e++;
		}
		while (v < 1) {
			v *= 2;
			e--;
		}
		if (e > 15)
			return sign | 0x7c00;
		if (e < -14)
			return sign | Math.round(Math.abs(value) / Math.pow(2, -24));
		var mantissa = Math.round((v - 1) * 1024);
		if (mantissa == 1024) {
			mantissa = 0;
			e++;
		}
		return sign | (e + 15) << 10 | mantissa;
	}

	// Uploads a mesh: one buffer of records, its indices, and what is retained on the CPU.

	@:allow(helix.render)
	function upload(mesh:MeshData):Void {
		var count = Std.int(mesh.positions.length / 3);
		if (count == 0 || mesh.positions.length % 3 != 0)
			throw "helix-render: a mesh without positions, x, y and z each";
		inline function check(length:Int, per:Int, name:String)
			if (length >= 0 && length != count * per)
				throw 'helix-render: a mesh of $count vertices with $length $name. A mesh requires $per $name a vertex';
		check(mesh.normals == null ? -1 : mesh.normals.length, 3, "normals");
		check(mesh.texCoords == null ? -1 : mesh.texCoords.length, 2, "texture coordinates");
		check(mesh.tangents == null ? -1 : mesh.tangents.length, 4, "tangents");
		check(mesh.colors == null ? -1 : mesh.colors.length, 4, "colors");
		check(mesh.jointIndices == null ? -1 : mesh.jointIndices.length, 4, "joints");
		check(mesh.weights == null ? -1 : mesh.weights.length, 4, "weights");
		var skinned = mesh.jointIndices != null && mesh.weights != null;
		var present = [
			true,
			mesh.normals != null,
			mesh.texCoords != null,
			false,
			mesh.tangents != null,
			mesh.colors != null,
			skinned,
			skinned
		];
		var bits = 0, stride = 0;
		for (i in 0...present.length)
			if (present[i]) {
				bits |= 1 << i;
				stride += SIZES[i];
			}
		var bytes = haxe.io.Bytes.alloc(stride * count);
		for (v in 0...count) {
			var at = v * stride;
			for (k in 0...3)
				bytes.setFloat(at + k * 4, mesh.positions[v * 3 + k]);
			at += 12;
			if (mesh.normals != null) {
				for (k in 0...3)
					bytes.setFloat(at + k * 4, mesh.normals[v * 3 + k]);
				at += 12;
			}
			if (mesh.texCoords != null) {
				for (k in 0...2)
					bytes.setFloat(at + k * 4, mesh.texCoords[v * 2 + k]);
				at += 8;
			}
			if (mesh.tangents != null) {
				for (k in 0...4)
					bytes.setFloat(at + k * 4, mesh.tangents[v * 4 + k]);
				at += 16;
			}
			if (mesh.colors != null) {
				for (k in 0...4)
					bytes.set(at + k, Math.round(Math.max(0, Math.min(1, mesh.colors[v * 4 + k])) * 255));
				at += 4;
			}
			if (skinned) {
				for (k in 0...4)
					bytes.setUInt16(at + k * 2, half(mesh.jointIndices[v * 4 + k]));
				at += 8;
				for (k in 0...4)
					bytes.set(at + k, Math.round(Math.max(0, Math.min(1, mesh.weights[v * 4 + k])) * 255));
				at += 4;
			}
		}
		var r = renderer;
		buffer = r.graphics.createStaticBuffer(bytes, bytes.length, false);
		indices = mesh.indices == null ? null : mesh.indices.copy();
		indexBuffer = 0;
		if (indices != null && indices.length > 0) {
			var ib = haxe.io.Bytes.alloc(indices.length * 4);
			for (i in 0...indices.length)
				ib.setInt32(i * 4, indices[i]);
			indexBuffer = r.graphics.createStaticBuffer(ib, ib.length, true);
		}
		edgeBuffer = 0;
		edgeCount = 0;
		layout = layoutOf(bits);
		positions = mesh.positions.copy();
		joints = skinned ? mesh.jointIndices.copy() : null;
		weights = skinned ? mesh.weights.copy() : null;
		vertexCount = count;
		triangleCount = Std.int((indices != null ? indices.length : count) / 3);
		hasJoints = skinned;
		morphTargetCount = 0;
		bounds.makeEmpty();
		for (v in 0...count)
			bounds.expand(positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2]);
		jointBoxes.resize(0);
		if (skinned)
			for (v in 0...count)
				for (k in 0...4)
					if (weights[v * 4 + k] > 0) {
						var j = joints[v * 4 + k];
						while (jointBoxes.length <= j)
							jointBoxes.push(new Aabb3d());
						jointBoxes[j].expand(positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2]);
					}
	}

	// The indices of each triangle's edges, generated the first time the mesh is drawn as its edges.

	@:allow(helix.render)
	function edges():Int {
		if (edgeBuffer != 0)
			return edgeBuffer;
		var list = [];
		for (t in 0...triangleCount) {
			var a = indices != null ? indices[t * 3] : t * 3,
				b = indices != null ? indices[t * 3 + 1] : t * 3 + 1,
				c = indices != null ? indices[t * 3 + 2] : t * 3 + 2;
			for (i in [a, b, b, c, c, a])
				list.push(i);
		}
		var bytes = haxe.io.Bytes.alloc(MathTools.max(4, list.length * 4));
		for (i in 0...list.length)
			bytes.setInt32(i * 4, list[i]);
		edgeBuffer = renderer.graphics.createStaticBuffer(bytes, bytes.length, true);
		edgeCount = list.length;
		return edgeBuffer;
	}

	// The box around the mesh as a skin poses it, by its joints' boxes, in the mesh's units before its transform. Each joint's box is
	// moved by its center and its half sizes through the matrix's absolute values (Arvo's), which produces the box around its eight moved
	// corners exactly.

	@:allow(helix.render)
	function skinnedBounds(skinning:Array<Matrix4>, out:Aabb3d):Aabb3d {
		out.makeEmpty();
		for (j in 0...jointBoxes.length) {
			var b = jointBoxes[j];
			if (b.isEmpty || j >= skinning.length)
				continue;
			var m = skinning[j];
			var cx = (b.minX + b.maxX) * .5,
				cy = (b.minY + b.maxY) * .5,
				cz = (b.minZ + b.maxZ) * .5;
			var hx = (b.maxX - b.minX) * .5,
				hy = (b.maxY - b.minY) * .5,
				hz = (b.maxZ - b.minZ) * .5;
			var x = m.m0 * cx + m.m4 * cy + m.m8 * cz + m.m12,
				y = m.m1 * cx + m.m5 * cy + m.m9 * cz + m.m13,
				z = m.m2 * cx + m.m6 * cy + m.m10 * cz + m.m14;
			var ex = Math.abs(m.m0) * hx + Math.abs(m.m4) * hy + Math.abs(m.m8) * hz,
				ey = Math.abs(m.m1) * hx + Math.abs(m.m5) * hy + Math.abs(m.m9) * hz,
				ez = Math.abs(m.m2) * hx + Math.abs(m.m6) * hy + Math.abs(m.m10) * hz;
			out.expand(x - ex, y - ey, z - ez);
			out.expand(x + ex, y + ey, z + ez);
		}
		return out;
	}
}
