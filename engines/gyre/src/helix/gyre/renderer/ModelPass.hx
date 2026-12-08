package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.services.shaders.Shader;

/** The models' opaque pass: each visible part of each model the walk places is culled by its mesh's box in the world against the
	camera's frustum, sorted by its material and its mesh, and a run of one mesh and one material is one instanced draw, each instance a
	56-byte record of its world matrix's top three rows, its model's tint and its first bone. The records of a frame are appended to one
	stream buffer. Every surface is drawn unlit, at its material's color times its texture, its vertices' colors and its model's tint.

	Installed by the first `Model3d`, which installs the walk too, so an application without models doesn't link the meshes' uploads or
	the pass. Cribbed from helix-render's `Batch3d` (the instance records and the sort) and helix-raylib's `MeshGpu`. */
@:noCompletion
@:allow(helix.gyre)
class ModelPass {
	// A record's bytes: the world matrix's top three rows (12 floats), the tint (4 bytes) and the first bone (a float).
	static inline final RECORD_BYTES = 56;
	// The color a surface is drawn with after its texture failed to load.
	static inline final FAILED = 0xffff00ff;

	// The models the walk placed this frame, and each one's drawn world matrix.
	static final models:Array<Model3d> = [];
	static final worlds:Array<Matrix4> = [];
	static var modelCount = 0;

	// Installs the pass, and the walk that places the models, called by each model as it is created.
	static function install():Void {
		if (SceneWalk.collect == null) {
			SceneWalk.installPlacing();
			SceneWalk.collect = collect;
			SceneWalk.drawCollected = draw;
		}
	}

	// A model placed by the walk, at its drawn world matrix.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void {
		models[modelCount] = cast node;
		worlds[modelCount] = world;
		modelCount++;
	}

	// The models placed this frame drawn, after the walk.
	static function draw(renderer:Renderer, scene:Scene):Void {
		if (modelCount > 0)
			renderer.useModelPass().drawModels(scene);
		for (i in 0...modelCount)
			models[i] = null;
		modelCount = 0;
	}

	final graphics:IGraphics;
	final renderer:Renderer;
	var program:Null<Program> = null;
	var pipeline = 0;
	var surfaceTextures:Null<SurfaceTextures> = null;
	// The 1x1 white texture a surface without a texture is drawn with, and the magenta one a failed texture is; 0 until first used and
	// after a lost context.
	var whiteTexture = 0;
	var failedTexture = 0;
	// The frame's records, the stream buffer they are appended to and its capacity in bytes (0 until the first draw), and the buffers a
	// larger one replaced, disposed at the next frame's start.
	var records = Bytes.alloc(RECORD_BYTES * 64);
	var buffer = 0;
	var capacity = 0;
	final retired:Array<Int> = [];
	// The frame's drawn parts: each one's mesh copy, material, texture, record's model and world matrix, and its sort keys (the
	// material's and the mesh's handles), by its index; order is the indices sorted.
	final copies:Array<MeshCopy> = [];
	final materials:Array<Material3d> = [];
	final partTextures:Array<Int> = [];
	final partModels:Array<Model3d> = [];
	final partWorlds:Array<Matrix4> = [];
	final materialKeys:Array<Int> = [];
	final meshKeys:Array<Int> = [];
	final order:Array<Int> = [];
	final box = new Aabb3d();
	final drawBuffers = [0, 0];
	final offsets = [0, 0];
	final textures = [0];
	final samplings:Array<Sampling> = [SURFACE];

	// How a surface's texture is sampled: filtered linearly between its mipmaps, repeated past its edges.
	static inline final SURFACE:Sampling = new Sampling(Linear, Repeat, Repeat);

	// The order of two parts by their indices: by their material's handle, then their mesh's. Created once, so a sort doesn't allocate it.
	final comparison:(a:Int, b:Int) -> Int;

	function new(renderer:Renderer) {
		this.renderer = renderer;
		comparison = (a, b) -> materialKeys[a] != materialKeys[b] ? materialKeys[a] - materialKeys[b] : meshKeys[a] - meshKeys[b];
		graphics = renderer.graphics;
		renderer.starts.push(startFrame);
		renderer.restores.push(restored);
	}

	// The program's shader: unlit.vert and unlit.frag, compiled as the application builds.
	static function shader():Shader
		return Shader.compile("shaders/unlit.vert", "shaders/unlit.frag");

	// The buffers a larger one replaced in the last frame disposed.
	function startFrame():Void {
		for (b in retired)
			graphics.disposeBuffer(b);
		retired.resize(0);
	}

	// The visible parts of the models placed this frame culled, sorted and drawn.
	function drawModels(scene:Scene):Void {
		var camera = scene.camera;
		var frustum = camera.drawnFrustum;
		var application = scene.owner;
		if (frustum == null || application == null)
			return;
		var meshes = renderer.useMeshes();
		var count = 0;
		for (m in 0...modelCount) {
			var model = models[m], world = worlds[m];
			var shared = model.materialHandle;
			for (part in model.parts) {
				if (!part.visible)
					continue;
				var copy = meshes.copyOf(part.meshHandle);
				if (copy == null)
					continue;
				var handle = shared != ResourceHandle.none ? shared : part.materialHandle;
				var material = handle.resource;
				if (material == null)
					continue;
				if (!frustum.intersectsBounds(placeBox(copy.bounds, world)))
					continue;
				var texture = resolve(material, application);
				if (texture == 0)
					continue;
				copies[count] = copy;
				materials[count] = material;
				partTextures[count] = texture;
				partModels[count] = model;
				partWorlds[count] = world;
				materialKeys[count] = handle.toInt();
				meshKeys[count] = part.meshHandle.toInt();
				order[count] = count;
				count++;
			}
		}
		if (count > 0)
			drawParts(count, application.window, camera.drawnViewProjection);
		for (i in 0...count) {
			copies[i] = null;
			materials[i] = null;
			partModels[i] = null;
			partWorlds[i] = null;
		}
	}

	// The parts sorted into runs of one material and one mesh, their records appended, and each run drawn as instances.
	function drawParts(count:Int, window:helix.services.window.Window, viewProjection:Matrix4):Void {
		order.resize(count);
		haxe.ds.ArraySort.sort(order, comparison);
		var bytes = count * RECORD_BYTES;
		if (bytes > records.length) {
			var size = records.length;
			while (size < bytes)
				size *= 2;
			records = Bytes.alloc(size);
		}
		for (k in 0...count)
			writeRecord(k * RECORD_BYTES, order[k]);
		if (bytes > capacity) {
			if (buffer != 0)
				retired.push(buffer);
			capacity = Std.int(Math.max(bytes, capacity * 2));
			capacity = (capacity + 3) & ~3;
			buffer = graphics.createBuffer(capacity);
		}
		var offset = graphics.appendBuffer(buffer, records, bytes);
		var viewportHeight = window.viewportHeight;
		graphics.applyViewport(window.viewportX, renderer.frameHeight - window.viewportY - viewportHeight, window.viewportWidth, viewportHeight);
		var p = useProgram();
		writeViewProjection(p, viewProjection);
		drawBuffers[1] = buffer;
		offsets[1] = offset;
		var first = 0;
		while (first < count) {
			var lead = order[first];
			var last = first + 1;
			while (last < count && materialKeys[order[last]] == materialKeys[lead] && meshKeys[order[last]] == meshKeys[lead])
				last++;
			var copy = copies[lead];
			meshesUpload(copy);
			writeColor(p, materials[lead].color);
			drawBuffers[0] = copy.vertexBuffer;
			textures[0] = partTextures[lead];
			graphics.draw(pipeline, drawBuffers, offsets, copy.indexBuffer, 0, copy.indexCount, first, last - first, textures, samplings, p.uniforms);
			first = last;
		}
	}

	// A mesh's buffers created at its first draw.
	inline function meshesUpload(copy:MeshCopy):Void
		if (copy.vertexBuffer == 0)
			renderer.useMeshes().upload(copy);

	// A part's record written at a byte offset: its world matrix's rows, its model's tint as four bytes, and its first bone (0, as the
	// skinning isn't built).
	function writeRecord(at:Int, part:Int):Void {
		var w = partWorlds[part];
		var r = records;
		r.setFloat(at, w.m0);
		r.setFloat(at + 4, w.m4);
		r.setFloat(at + 8, w.m8);
		r.setFloat(at + 12, w.m12);
		r.setFloat(at + 16, w.m1);
		r.setFloat(at + 20, w.m5);
		r.setFloat(at + 24, w.m9);
		r.setFloat(at + 28, w.m13);
		r.setFloat(at + 32, w.m2);
		r.setFloat(at + 36, w.m6);
		r.setFloat(at + 40, w.m10);
		r.setFloat(at + 44, w.m14);
		var tint = partModels[part].tint;
		// The tint's bytes red, green, blue and alpha in memory, one little-endian word.
		r.setInt32(at + 48, (tint >>> 24) << 24 | (tint & 0xff) << 16 | (tint & 0xff00) | ((tint >> 16) & 0xff));
		r.setFloat(at + 52, 0);
	}

	// A mesh's box placed in the world by a matrix: the box around its eight corners.
	function placeBox(local:Aabb3d, world:Matrix4):Aabb3d {
		box.makeEmpty();
		for (corner in 0...8) {
			var x = corner & 1 == 0 ? local.minX : local.maxX,
				y = corner & 2 == 0 ? local.minY : local.maxY,
				z = corner & 4 == 0 ? local.minZ : local.maxZ;
			box.expand(world.m0 * x
				+ world.m4 * y
				+ world.m8 * z
				+ world.m12, world.m1 * x
				+ world.m5 * y
				+ world.m9 * z
				+ world.m13,
				world.m2 * x
				+ world.m6 * y
				+ world.m10 * z
				+ world.m14);
		}
		return box;
	}

	// The texture a material is drawn with: its image's with mipmaps, its file's image, white without either, magenta after its image
	// failed; 0 while its image loads.
	function resolve(material:Material3d, application:Application):Int {
		var handle = material.textureHandle;
		var image = material.fileImage;
		if (handle == ResourceHandle.none && image == null)
			return material.fileImageFailed ? failed() : white();
		if (handle != ResourceHandle.none && handle.failed)
			return failed();
		if (surfaceTextures == null) {
			surfaceTextures = new SurfaceTextures(graphics, application);
			renderer.restores.push(surfaceTextures.restored);
		}
		if (handle != ResourceHandle.none)
			return handle.ready ? surfaceTextures.texture(handle) : 0;
		return surfaceTextures.fileTexture(image, material.fileImageData());
	}

	function white():Int {
		if (whiteTexture == 0)
			whiteTexture = solid(0xffffffff);
		return whiteTexture;
	}

	function failed():Int {
		if (failedTexture == 0)
			failedTexture = solid(FAILED);
		return failedTexture;
	}

	// A 1x1 texture of a color.
	function solid(color:Int):Int {
		var texel = Bytes.alloc(4);
		texel.set(0, (color >> 16) & 0xff);
		texel.set(1, (color >> 8) & 0xff);
		texel.set(2, color & 0xff);
		texel.set(3, color >>> 24);
		return graphics.createTexture(1, 1, [texel]);
	}

	// The program and its pipeline, created at the first draw.
	function useProgram():Program {
		if (program == null) {
			var p = new Program(graphics, shader());
			program = p;
			var s = p.shader;
			pipeline = graphics.createPipeline({
				shader: p.handle,
				buffers: [
					{
						stride: GpuMeshes.VERTEX_BYTES,
						instanced: false,
						attributes: [
							{slot: s.getAttribute("vertexPosition").slot, format: Float3, offset: 0},
							{slot: s.getAttribute("vertexTexCoord").slot, format: Float2, offset: 24},
							{slot: s.getAttribute("vertexColor").slot, format: UByte4Norm, offset: 32}
						]
					},
					{
						stride: RECORD_BYTES,
						instanced: true,
						attributes: [
							{slot: s.getAttribute("instanceRow0").slot, format: Float4, offset: 0},
							{slot: s.getAttribute("instanceRow1").slot, format: Float4, offset: 16},
							{slot: s.getAttribute("instanceRow2").slot, format: Float4, offset: 32},
							{slot: s.getAttribute("instanceTint").slot, format: UByte4Norm, offset: 48}
						]
					}
				],
				primitive: Triangles,
				indexed: true,
				blend: Blend.OPAQUE,
				depthTest: LessEqual,
				depthWrite: true,
				cull: Back,
				clockwise: false,
				depthOnly: false,
				flip: None
			});
		}
		return program;
	}

	// The camera's view and projection written into the program's viewProjection.
	function writeViewProjection(p:Program, m:Matrix4):Void {
		var block = p.blockOf("viewProjection"),
			at = p.offsetOf("viewProjection");
		block.setFloat(at, m.m0);
		block.setFloat(at + 4, m.m1);
		block.setFloat(at + 8, m.m2);
		block.setFloat(at + 12, m.m3);
		block.setFloat(at + 16, m.m4);
		block.setFloat(at + 20, m.m5);
		block.setFloat(at + 24, m.m6);
		block.setFloat(at + 28, m.m7);
		block.setFloat(at + 32, m.m8);
		block.setFloat(at + 36, m.m9);
		block.setFloat(at + 40, m.m10);
		block.setFloat(at + 44, m.m11);
		block.setFloat(at + 48, m.m12);
		block.setFloat(at + 52, m.m13);
		block.setFloat(at + 56, m.m14);
		block.setFloat(at + 60, m.m15);
	}

	// A material's color written into the program's surfaceColor, each channel 0 to 1.
	function writeColor(p:Program, color:Int):Void {
		var block = p.blockOf("surfaceColor"), at = p.offsetOf("surfaceColor");
		block.setFloat(at, ((color >> 16) & 0xff) / 255);
		block.setFloat(at + 4, ((color >> 8) & 0xff) / 255);
		block.setFloat(at + 8, (color & 0xff) / 255);
		block.setFloat(at + 12, (color >>> 24) / 255);
	}

	// After a lost context: the textures are created again at their next use. The stream buffer, the program and its pipeline are
	// created again by the platform under their handles.
	function restored():Void {
		whiteTexture = failedTexture = 0;
	}
}
