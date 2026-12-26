package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.Performance;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** The decals at `DecalQuality.Simple`: each one's triangles, cut from the parts under it by the six sides of its box, drawn over the opaque
	models in the tree's order, each a draw that multiplies the color there by the picture (`decal_cut.frag`), and a second that adds the
	color it emits when it has one. The color there is lit already, so a decal has the surface's light and shadows for one texture read a
	pixel.

	A decal's triangles are cut once, and again as it or a part under it moves, is added or leaves the camera's view. They are cut from the parts
	of models that aren't animated, whose surface shader doesn't discard or move a vertex. */
@:noCompletion
@:allow(helix.gyre)
class DecalCuts {
	// A cut vertex's bytes: its place in the world (3 floats), the picture's texture coordinates (2 floats), and how much of the decal is
	// visible on a surface so steep (a float).
	static inline final VERTEX_BYTES = 24;
	// The cosines between a surface and the way the picture is laid from at which a decal has faded out and is whole, as decals.glsl has them.
	static inline final STEEP = .25;
	static inline final FACING = .6;

	final pass:ModelPass;
	final graphics:IGraphics;
	// The buffers of the cuts replaced and of the decals disposed since the last frame's start, disposed at the next one's.
	final retired:Array<Int> = [];
	// Counted up by a lost context, after which a cut of an earlier count is cut again.
	var restores = 0;
	// The parts under the layer's decals, by the decal's index in Decals.shown: each pair's decal and its part's index in the models' pass, in the
	// parts' order.
	final pairDecals:Array<Int> = [];
	final pairParts:Array<Int> = [];
	var pairCount = 0;
	// The vertices being cut, and their count.
	var vertices = Bytes.alloc(VERTEX_BYTES * 96);
	var vertexCount = 0;
	// A triangle's polygon in the box as its sides cut it, x, y and z a corner, and the one it is cut into.
	var polygon:Array<Float> = [for (_ in 0...30) 0.];
	var cutPolygon:Array<Float> = [for (_ in 0...30) 0.];
	final inverse = new Matrix4();
	final toBox = new Matrix4();
	var program:Null<Program> = null;
	// The pipelines that multiply and add, 0 until the first draw.
	var multiply = 0;
	var add = 0;
	final buffers = [0];
	final textures = [0];
	final samplings = [new Sampling(Linear, Clamp, Clamp, Linear)];

	function new(pass:ModelPass) {
		this.pass = pass;
		graphics = pass.graphics;
		pass.renderer.starts.push(startFrame);
		pass.renderer.restores.push(restored);
	}

	function startFrame():Void {
		for (buffer in retired)
			graphics.disposeBuffer(buffer);
		retired.resize(0);
	}

	// After a lost context: the platform has disposed every static buffer.
	function restored():Void {
		retired.resize(0);
		restores++;
	}

	function begin():Void
		pairCount = 0;

	// A part under a decal, by the decal's index in Decals.shown, unless its vertices or its pixels aren't where its mesh has them.
	function addPart(decal:Int, part:Int):Void {
		if (pass.partModels[part].posing != null)
			return;
		var material = pass.materials[part];
		if (material.shaderHandle != ResourceHandle.none && ModelPass.castsBySurface != null && ModelPass.castsBySurface(material))
			return;
		pairDecals[pairCount] = decal;
		pairParts[pairCount] = part;
		pairCount++;
	}

	// The layer's decals drawn over its opaque parts, each cut first when what is under it changed.
	function draw(decals:Decals, application:Application):Void {
		if (pairCount == 0)
			return;
		pass.useSurfaceTextures(application);
		pass.renderer.applyWindowViewport(application.window);
		var p = useProgram();
		pass.writeViewProjection(p, pass.viewProjection);
		for (i in 0...decals.shownCount) {
			var decal = decals.shown[i];
			var cut = decal.cut;
			if (cut == null)
				cut = decal.cut = new DecalCut();
			if (changed(cut, i, decals.boxWorlds[i]))
				cutDecal(cut, i, decals.boxWorlds[i]);
			if (cut.vertexCount == 0)
				continue;
			buffers[0] = cut.buffer;
			textures[0] = pass.surfaceTextures.texture(decal.textureHandle);
			var alpha = p.blockOf("decalAlpha");
			alpha.setFloat(p.offsetOf("decalAlpha"), (decal.tint >>> 24) / 255);
			drawCut(p, multiply, decal.tint, 0, cut.vertexCount);
			if (decal.emissive & 0xffffff != 0)
				drawCut(p, add, decal.emissive, 1, cut.vertexCount);
		}
	}

	function drawCut(p:Program, pipeline:Int, color:Int, added:Float, count:Int):Void {
		ModelPass.writeFour(p, "decalColor", ((color >> 16) & 0xff) / 255, ((color >> 8) & 0xff) / 255, (color & 0xff) / 255, added);
		graphics.draw(pipeline, buffers, null, 0, 0, count, 0, 1, textures, samplings, p.uniforms);
		Performance.countDraw(count, 1);
	}

	// Whether a decal's box or the parts under it, their meshes and their places, aren't those it was cut with.
	function changed(cut:DecalCut, decal:Int, box:Matrix4):Bool {
		if (cut.owner != this || cut.restore != restores || !same(box, cut.places, 0))
			return true;
		var count = 0;
		for (k in 0...pairCount) {
			if (pairDecals[k] != decal)
				continue;
			var part = pairParts[k];
			if (count == cut.partCount
				|| cut.copies[count] != pass.copies[part]
				|| !same(pass.meshWorlds[part], cut.places, (count + 1) * 12))
				return true;
			count++;
		}
		return count != cut.partCount;
	}

	static function same(m:Matrix4, places:Array<Float>, at:Int):Bool
		return places[at] == m.m0 && places[at + 1] == m.m1 && places[at + 2] == m.m2 && places[at + 3] == m.m4 && places[at + 4] == m.m5
			&& places[at + 5] == m.m6 && places[at + 6] == m.m8 && places[at + 7] == m.m9 && places[at + 8] == m.m10 && places[at + 9] == m.m12
			&& places[at + 10] == m.m13 && places[at + 11] == m.m14;

	static function keep(m:Matrix4, places:Array<Float>, at:Int):Void {
		places[at] = m.m0;
		places[at + 1] = m.m1;
		places[at + 2] = m.m2;
		places[at + 3] = m.m4;
		places[at + 4] = m.m5;
		places[at + 5] = m.m6;
		places[at + 6] = m.m8;
		places[at + 7] = m.m9;
		places[at + 8] = m.m10;
		places[at + 9] = m.m12;
		places[at + 10] = m.m13;
		places[at + 11] = m.m14;
	}

	// A decal's triangles cut from the parts under it, into a new buffer.
	function cutDecal(cut:DecalCut, decal:Int, box:Matrix4):Void {
		cut.retire();
		cut.owner = this;
		cut.restore = restores;
		keep(box, cut.places, 0);
		vertexCount = 0;
		box.invert(inverse);
		var count = 0;
		for (k in 0...pairCount) {
			if (pairDecals[k] != decal)
				continue;
			var part = pairParts[k];
			cut.copies[count] = pass.copies[part];
			keep(pass.meshWorlds[part], cut.places, (count + 1) * 12);
			count++;
			cutPart(pass.copies[part], pass.meshWorlds[part], box);
		}
		for (k in count...cut.partCount)
			cut.copies[k] = null;
		cut.partCount = count;
		cut.vertexCount = vertexCount;
		if (vertexCount > 0)
			cut.buffer = graphics.createStaticBuffer(vertices.length == vertexCount * VERTEX_BYTES ? vertices : vertices.sub(0, vertexCount * VERTEX_BYTES),
				vertexCount * VERTEX_BYTES, false);
	}

	// A part's triangles inside a decal's box added to the vertices, cut by its sides.
	function cutPart(copy:MeshCopy, world:Matrix4, box:Matrix4):Void {
		var m = Matrix4.compose(world, inverse, toBox);
		var mesh = copy.mesh;
		var positions = mesh.positions, indices = mesh.indices;
		var upLength = Math.sqrt(box.m4 * box.m4 + box.m5 * box.m5 + box.m6 * box.m6);
		var upX = box.m4 / upLength,
			upY = box.m5 / upLength,
			upZ = box.m6 / upLength;
		var side = ModelPass.mirrors(world) ? -1. : 1.;
		for (t in 0...mesh.triangleCount) {
			// Read for each triangle, as clip swaps the polygons.
			var corners = polygon;
			for (c in 0...3) {
				var v = (indices != null ? indices[t * 3 + c] : t * 3 + c) * 3;
				var x = positions[v],
					y = positions[v + 1],
					z = positions[v + 2];
				corners[c * 3] = m.m0 * x + m.m4 * y + m.m8 * z + m.m12;
				corners[c * 3 + 1] = m.m1 * x + m.m5 * y + m.m9 * z + m.m13;
				corners[c * 3 + 2] = m.m2 * x + m.m6 * y + m.m10 * z + m.m14;
			}
			if (beside(corners, 0) || beside(corners, 1) || beside(corners, 2))
				continue;
			// The triangle's normal in the world, from its sides there.
			var ax = corners[3] - corners[0],
				ay = corners[4] - corners[1],
				az = corners[5] - corners[2];
			var bx = corners[6] - corners[0],
				by = corners[7] - corners[1],
				bz = corners[8] - corners[2];
			var wax = box.m0 * ax + box.m4 * ay + box.m8 * az,
				way = box.m1 * ax + box.m5 * ay + box.m9 * az,
				waz = box.m2 * ax + box.m6 * ay + box.m10 * az;
			var wbx = box.m0 * bx + box.m4 * by + box.m8 * bz,
				wby = box.m1 * bx + box.m5 * by + box.m9 * bz,
				wbz = box.m2 * bx + box.m6 * by + box.m10 * bz;
			var nx = way * wbz - waz * wby,
				ny = waz * wbx - wax * wbz,
				nz = wax * wby - way * wbx;
			var length = Math.sqrt(nx * nx + ny * ny + nz * nz);
			if (length == 0)
				continue;
			var share = (side * (nx * upX + ny * upY + nz * upZ) / length - STEEP) / (FACING - STEEP);
			if (share <= 0)
				continue;
			if (share > 1)
				share = 1;
			addPolygon(clip(), share * share * (3 - 2 * share), box);
		}
	}

	// Whether a triangle's three corners are past one side of the box along an axis.
	static inline function beside(corners:Array<Float>, axis:Int):Bool {
		var a = corners[axis], b = corners[axis + 3], c = corners[axis + 6];
		return a > .5 && b > .5 && c > .5 || a < -.5 && b < -.5 && c < -.5;
	}

	// The triangle in polygon cut by the box's six sides in turn, each retaining what is inside it; returns its count of corners.
	function clip():Int {
		var count = 3;
		for (axis in 0...3)
			for (sign in 0...2) {
				if (count < 3)
					return 0;
				var way = sign == 0 ? 1. : -1.;
				var from = polygon, to = cutPolygon;
				var kept = 0;
				var last = (count - 1) * 3;
				var lastPast = from[last + axis] * way - .5;
				for (c in 0...count) {
					var at = c * 3;
					var past = from[at + axis] * way - .5;
					if ((past > 0) != (lastPast > 0)) {
						// The side crosses the edge from the last corner to this one.
						var share = lastPast / (lastPast - past);
						for (k in 0...3)
							to[kept * 3 + k] = from[last + k] + (from[at + k] - from[last + k]) * share;
						kept++;
					}
					if (past <= 0) {
						for (k in 0...3)
							to[kept * 3 + k] = from[at + k];
						kept++;
					}
					last = at;
					lastPast = past;
				}
				count = kept;
				polygon = to;
				cutPolygon = from;
			}
		return count;
	}

	// The cut polygon added to the vertices as triangles about its first corner.
	function addPolygon(count:Int, cover:Float, box:Matrix4):Void {
		if (count < 3)
			return;
		var bytes = (vertexCount + (count - 2) * 3) * VERTEX_BYTES;
		if (bytes > vertices.length) {
			var size = vertices.length * 2;
			while (size < bytes)
				size *= 2;
			var larger = Bytes.alloc(size);
			larger.blit(0, vertices, 0, vertexCount * VERTEX_BYTES);
			vertices = larger;
		}
		for (c in 1...count - 1) {
			addVertex(0, cover, box);
			addVertex(c, cover, box);
			addVertex(c + 1, cover, box);
		}
	}

	function addVertex(corner:Int, cover:Float, box:Matrix4):Void {
		var x = polygon[corner * 3],
			y = polygon[corner * 3 + 1],
			z = polygon[corner * 3 + 2];
		var at = vertexCount++ * VERTEX_BYTES, out = vertices;
		out.setFloat(at, box.m0 * x + box.m4 * y + box.m8 * z + box.m12);
		out.setFloat(at + 4, box.m1 * x + box.m5 * y + box.m9 * z + box.m13);
		out.setFloat(at + 8, box.m2 * x + box.m6 * y + box.m10 * z + box.m14);
		out.setFloat(at + 12, x + .5);
		out.setFloat(at + 16, z + .5);
		out.setFloat(at + 20, cover);
	}

	function useProgram():Program {
		if (program == null) {
			program = new Program(graphics, Shader.compile("shaders/decal_cut.vert", "shaders/decal_cut.frag"));
			multiply = createPipeline(program, new Blend(DestinationColor, Zero, Add, Zero, One));
			add = createPipeline(program, new Blend(One, One, Add, Zero, One));
		}
		return program;
	}

	// A pipeline of the cuts: drawn over what is there, depth tested nearer than they are, as their places aren't to the bit the surface's.
	function createPipeline(p:Program, blend:Blend):Int {
		var s = p.shader;
		return graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{
					stride: VERTEX_BYTES,
					instanced: false,
					attributes: [
						{slot: s.getAttribute("vertexPosition").slot, format: Float3, offset: 0},
						{slot: s.getAttribute("vertexTexCoord").slot, format: Float2, offset: 12},
						{slot: s.getAttribute("vertexCover").slot, format: Float1, offset: 20}
					]
				}
			],
			primitive: Triangles,
			indexed: false,
			blend: blend,
			depthTest: LessEqual,
			depthWrite: false,
			depthBias: -2,
			depthSlopeBias: -1,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ViewProjection,
			flipBlockSlot: p.placeOf("viewProjection").blockSlot,
			flipOffset: p.placeOf("viewProjection").offset
		});
	}
}

/** A decal's triangles as `DecalCuts` last cut them: their buffer, 0 without any, and what they were cut with. */
@:noCompletion
@:allow(helix.gyre)
class DecalCut {
	var buffer = 0;
	var vertexCount = 0;
	// What cut it, null before the first cut, and its count of lost contexts then.
	var owner:Null<DecalCuts> = null;
	var restore = 0;
	// The parts' meshes, and the first three rows of the decal's box's matrix and then of each part's, 12 values each.
	final copies:Array<Null<MeshCopy>> = [];
	final places:Array<Float> = [];
	var partCount = 0;

	function new() {}

	// The buffer disposed at the next frame's start, unless a lost context has disposed it.
	function retire():Void {
		if (buffer != 0 && restore == owner.restores)
			owner.retired.push(buffer);
		buffer = vertexCount = 0;
	}
}
