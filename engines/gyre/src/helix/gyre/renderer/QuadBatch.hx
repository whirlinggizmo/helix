package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** Gyre's quad batch: the UI's rectangles and glyphs, the 2D layers' sprites (`addCorners`, by alpha, added or opaque), their shapes
	(`addCorners` of the white texture, a triangle a quad whose last two corners are the same) and their texts' glyphs
	(`addSampledCorners`, sampled as their font is), each a 52-byte
	record of its four corners, its region of a texture and its color, drawn as instances of one quad, and `Sprite3d`'s, a record of the same size of its place in the world, its sides, its region
	and its color (`addSprite`), drawn through a program of the sprites' own (`SpriteDraws`). Consecutive quads of one texture, one sampling and one program are one run, and
	a run is one draw. The records of a frame are appended to one stream buffer. A distance-field font's glyphs are drawn through a program
	of their own (`quad.vert` and `quad_distance.frag`), installed by `Resources.loadBmFontData`, so an application that doesn't load a
	baked font doesn't link it. An image batch (`UiImageBatch`, `SpriteBatch2d`, through `BatchQuads`) writes records of its own into the
	records, 32 bytes each, appends them to stream buffers of its own and draws them through the batches' program (`batch.vert` and
	`quad.frag`), linked by the first batch. Cribbed
	from helix-raylib's `Frame` (its sprite runs) and `shaders/sprite.vs`. */
@:noCompletion
@:allow(helix.gyre)
class QuadBatch {
	// A record's bytes: four corners' x and y, the region's u0, v0, u1 and v1 as floats, and the color as four bytes.
	static inline final RECORD_BYTES = 52;

	// The distance-field program's shader, set by the first load of a baked font. Without an initial value, as hxcpp resets a static's
	// initial value after the __init__s.
	static var distanceShader:Null<Void->Shader>;

	// Installs the distance-field program's shader, called by each load that can deliver a distance-field font.
	static function installDistance():Void {
		if (distanceShader == null)
			distanceShader = () -> Shader.compile("shaders/quad.vert", "shaders/quad_distance.frag");
	}

	final graphics:IGraphics;
	var records = Bytes.alloc(RECORD_BYTES * 256);
	#if js
	// The records' floats and colors, written through views rather than Bytes.setFloat; created again when the records grow.
	var floats:js.lib.Float32Array;
	var words:js.lib.Uint32Array;
	#end
	var count = 0;
	// The runs: each one's texture, sampling, program (0 the quads' by alpha, 1 the distance field's, 2 the quads' added, 3 the quads'
	// opaque, 4 the images of the UI's models) and first record.
	final runTextures:Array<Int> = [];
	final runPrograms:Array<Int> = [];
	final runSamplings:Array<Int> = [];
	final runFirsts:Array<Int> = [];
	var runCount = 0;
	// The last run's texture, sampling and program, -1 without a run, so a quad of the same run is added without reading the arrays.
	var lastTexture = -1;
	var lastSampling = -1;
	var lastProgram = -1;
	// The stream buffer the records are appended to, and its capacity in bytes; 0 until the first flush.
	var buffer = 0;
	var capacity = 0;
	// The bytes appended to the buffer this frame.
	var appended = 0;
	// Buffers replaced by a larger one, disposed once the frame that drew from them has ended.
	final retired:Array<Int> = [];
	// The quad's four corner numbers, and its six indices; 0 until the first flush, and after a lost context.
	var corners = 0;
	var indices = 0;
	// The 1x1 white texture a rectangle of a color is drawn with; 0 until first used, and after a lost context.
	var whiteTexture = 0;
	var program:Null<Program> = null;
	// The distance-field program, created at its first run.
	var distanceProgram:Null<Program> = null;
	// The image batches' program (BatchQuads), created at its first draw, and its pipelines by blend (0 by alpha, 1 added, 2 opaque).
	var batchProgram:Null<Program> = null;
	final batchPipelines = [0, 0, 0];
	// The pipelines, by program (0 the quads', 1 the distance field's, blended by alpha, then the quads' added and opaque, which
	// Walk2d.programOf creates for the 2D layers' sprites, then the images of the UI's models, which UiModels creates); 0 until first used. A lost context creates them again under their handles.
	final pipelines = [0, 0, 0, 0, 0];
	// The view the quads are placed in: quadView's four values.
	var viewScaleX = 1.;
	var viewScaleY = 1.;
	var viewOffsetX = 0.;
	var viewOffsetY = 0.;
	final textures = [0];
	final samplings:Array<Sampling> = [Sampling.LINEAR];
	final buffers = [0, 0];
	final offsets = [0, 0];

	function new(graphics:IGraphics) {
		this.graphics = graphics;
		#if js
		floats = new js.lib.Float32Array(records.getData());
		words = new js.lib.Uint32Array(records.getData());
		#end
	}

	// The quads' shader: quad.vert and quad.frag, compiled as the application builds.
	static function shader():Shader
		return Shader.compile("shaders/quad.vert", "shaders/quad.frag");

	// The 1x1 white texture, for a rectangle of a color.
	function white():Int {
		if (whiteTexture == 0) {
			var texel = Bytes.alloc(4);
			texel.fill(0, 4, 255);
			whiteTexture = graphics.createTexture(1, 1, [texel]);
		}
		return whiteTexture;
	}

	// Starts a frame's quads: the buffers a larger one replaced in the last frame are disposed.
	function startFrame():Void {
		for (b in retired)
			graphics.disposeBuffer(b);
		retired.resize(0);
		appended = 0;
	}

	// The view's left and top, and the pass's pixels a unit of it is drawn across, set by measureView.
	var viewLeft = 0.;
	var viewTop = 0.;
	var unitWidth = 1.;
	var unitHeight = 1.;

	// Measures the view over the pass's viewport, for glyphs placed on its pixels. Returns the pixels a unit is drawn across, or 0 when
	// the view is stretched.
	function measureView(renderer:Renderer):Float {
		unitWidth = renderer.viewportWidth * viewScaleX / 2;
		unitHeight = renderer.viewportHeight * -viewScaleY / 2;
		viewLeft = -(viewOffsetX + 1) / viewScaleX;
		viewTop = (1 - viewOffsetY) / viewScaleY;
		return Math.abs(unitWidth - unitHeight) > unitHeight * .02 ? 0 : unitHeight;
	}

	// The place nearest one across the view, or down it, whose edge is a pixel's.
	inline function snapX(x:Float):Float
		return Math.round((x - viewLeft) * unitWidth) / unitWidth + viewLeft;

	inline function snapY(y:Float):Float
		return Math.round((y - viewTop) * unitHeight) / unitHeight + viewTop;

	// Starts the quads drawn in a view: a rectangle (from left, top, of width by height) drawn over the pass's viewport, in design pixels
	// for the UI. A pass flushes its quads before the next begins.
	function begin(left:Float, top:Float, width:Float, height:Float):Void {
		viewScaleX = 2 / width;
		viewScaleY = -2 / height;
		viewOffsetX = -1 - 2 * left / width;
		viewOffsetY = 1 + 2 * top / height;
	}

	// Adds a quad of a texture's region, its corners at left, top, right and bottom in design pixels, multiplied by a color,
	// 0xAARRGGBB, with its alpha multiplied by opacity. A distance-field glyph is drawn through the distance-field program.
	function add(texture:Int, sampling:Sampling, left:Float, top:Float, right:Float, bottom:Float, u0:Float, v0:Float, u1:Float, v1:Float, color:Int,
			opacity:Float, distance = false):Void {
		var alpha = Math.round((color >>> 24) * opacity);
		if (alpha <= 0)
			return;
		var programIndex = distance ? 1 : 0;
		if (texture != lastTexture || (sampling : Int) != lastSampling || programIndex != lastProgram) {
			runTextures[runCount] = lastTexture = texture;
			runSamplings[runCount] = lastSampling = sampling;
			runPrograms[runCount] = lastProgram = programIndex;
			runFirsts[runCount] = count;
			runCount++;
		}
		var at = count * RECORD_BYTES;
		if (at + RECORD_BYTES > records.length)
			growRecords(records.length * 2);
		// The corners in raylib's order: the top left, the bottom left, the bottom right, the top right.
		put(at, left);
		put(at + 4, top);
		put(at + 8, left);
		put(at + 12, bottom);
		put(at + 16, right);
		put(at + 20, bottom);
		put(at + 24, right);
		put(at + 28, top);
		put(at + 32, u0);
		put(at + 36, v0);
		put(at + 40, u1);
		put(at + 44, v1);
		// The color's bytes red, green, blue and alpha in memory, one little-endian word.
		putWord(at + 48, ((alpha > 255 ? 255 : alpha) << 24) | (color & 0xff) << 16 | (color & 0xff00) | ((color >> 16) & 0xff));
		count++;
	}

	// Adds a quad of a texture's region through a program (0 by alpha, 2 added, 3 opaque, the last two created by Walk2d.programOf), its
	// four corners in design pixels in raylib's order (the top left, the bottom left, the bottom right and the top right of the region),
	// multiplied by a color, 0xAARRGGBB, its alpha multiplied by opacity: a 2D layer's sprite, turned and scaled by its node.
	function addCorners(texture:Int, programIndex:Int, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float, dy:Float, u0:Float, v0:Float,
			u1:Float, v1:Float, color:Int, opacity:Float):Void {
		var alpha = Math.round((color >>> 24) * opacity);
		if (alpha <= 0)
			return;
		if (texture != lastTexture || lastSampling != (Sampling.LINEAR : Int) || programIndex != lastProgram) {
			runTextures[runCount] = lastTexture = texture;
			runSamplings[runCount] = lastSampling = Sampling.LINEAR;
			runPrograms[runCount] = lastProgram = programIndex;
			runFirsts[runCount] = count;
			runCount++;
		}
		var at = count * RECORD_BYTES;
		if (at + RECORD_BYTES > records.length)
			growRecords(records.length * 2);
		put(at, ax);
		put(at + 4, ay);
		put(at + 8, bx);
		put(at + 12, by);
		put(at + 16, cx);
		put(at + 20, cy);
		put(at + 24, dx);
		put(at + 28, dy);
		put(at + 32, u0);
		put(at + 36, v0);
		put(at + 40, u1);
		put(at + 44, v1);
		putWord(at + 48, ((alpha > 255 ? 255 : alpha) << 24) | (color & 0xff) << 16 | (color & 0xff00) | ((color >> 16) & 0xff));
		count++;
	}

	// Adds a quad of a texture's region through a sampling and a program (0 by alpha, 1 the distance field's), its four corners in design
	// pixels in raylib's order, multiplied by a color, 0xAARRGGBB, its alpha multiplied by opacity: a 2D layer's glyph, turned and scaled
	// by its node (Corners2d.region).
	function addSampledCorners(texture:Int, sampling:Sampling, programIndex:Int, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float,
			dy:Float, u0:Float, v0:Float, u1:Float, v1:Float, color:Int, opacity:Float):Void {
		var alpha = Math.round((color >>> 24) * opacity);
		if (alpha <= 0)
			return;
		if (texture != lastTexture || (sampling : Int) != lastSampling || programIndex != lastProgram) {
			runTextures[runCount] = lastTexture = texture;
			runSamplings[runCount] = lastSampling = sampling;
			runPrograms[runCount] = lastProgram = programIndex;
			runFirsts[runCount] = count;
			runCount++;
		}
		var at = count * RECORD_BYTES;
		if (at + RECORD_BYTES > records.length)
			growRecords(records.length * 2);
		put(at, ax);
		put(at + 4, ay);
		put(at + 8, bx);
		put(at + 12, by);
		put(at + 16, cx);
		put(at + 20, cy);
		put(at + 24, dx);
		put(at + 28, dy);
		put(at + 32, u0);
		put(at + 36, v0);
		put(at + 40, u1);
		put(at + 44, v1);
		putWord(at + 48, ((alpha > 255 ? 255 : alpha) << 24) | (color & 0xff) << 16 | (color & 0xff00) | ((color >> 16) & 0xff));
		count++;
	}

	// The records grown to a length in bytes, the records already added copied.
	inline function growRecords(length:Int):Void {
		var grown = Bytes.alloc(length);
		grown.blit(0, records, 0, count * RECORD_BYTES);
		records = grown;
		#if js
		floats = new js.lib.Float32Array(records.getData());
		words = new js.lib.Uint32Array(records.getData());
		#end
	}

	// The records grown, doubling, to contain at least a number of bytes.
	function ensureBytes(bytes:Int):Void {
		var length = records.length;
		while (length < bytes)
			length *= 2;
		if (length > records.length)
			growRecords(length);
	}

	// Writes a float into the records where add has room for it: natively without Bytes.setFloat's bounds check and call, in a page
	// through the records' float view. Cribbed from helix-raylib's Frame.
	inline function put(at:Int, value:Float):Void {
		#if cpp
		untyped __global__.__hxcpp_memory_set_float(records.getData(), at, value);
		#elseif js
		floats[at >> 2] = value;
		#else
		records.setFloat(at, value);
		#end
	}

	// Writes a 32-bit word into the records, little-endian, as setInt32 writes it.
	inline function putWord(at:Int, value:Int):Void {
		#if cpp
		untyped __global__.__hxcpp_memory_set_i32(records.getData(), at, value);
		#elseif js
		words[at >> 2] = value;
		#else
		records.setInt32(at, value);
		#end
	}

	// Adds a sprite of a texture's region, multiplied by a color, 0xAARRGGBB: its place in the world (x, y and z) and its sides along the
	// camera's right and up from there, in world units, in a run of its texture. The record's first four floats are the place and 0,
	// its next four the left, the bottom, the right and the top.
	function addSprite(texture:Int, x:Float, y:Float, z:Float, left:Float, bottom:Float, right:Float, top:Float, u0:Float, v0:Float, u1:Float, v1:Float,
			color:Int):Void {
		if (texture != lastTexture || lastSampling != (Sampling.LINEAR : Int) || lastProgram != 0) {
			runTextures[runCount] = lastTexture = texture;
			runSamplings[runCount] = lastSampling = Sampling.LINEAR;
			runPrograms[runCount] = lastProgram = 0;
			runFirsts[runCount] = count;
			runCount++;
		}
		var at = count * RECORD_BYTES;
		if (at + RECORD_BYTES > records.length)
			growRecords(records.length * 2);
		put(at, x);
		put(at + 4, y);
		put(at + 8, z);
		put(at + 12, 0);
		put(at + 16, left);
		put(at + 20, bottom);
		put(at + 24, right);
		put(at + 28, top);
		put(at + 32, u0);
		put(at + 36, v0);
		put(at + 40, u1);
		put(at + 44, v1);
		putWord(at + 48, (color >>> 24) << 24 | (color & 0xff) << 16 | (color & 0xff00) | ((color >> 16) & 0xff));
		count++;
	}

	// Draws the sprites added since the last flush through a program and a pipeline of the caller's, a run a draw, and starts again
	// empty.
	function flushThrough(p:Program, pipeline:Int):Void {
		if (count == 0)
			return;
		append();
		for (i in 0...runCount) {
			textures[0] = runTextures[i];
			samplings[0] = cast runSamplings[i];
			var first = runFirsts[i],
				last = i + 1 < runCount ? runFirsts[i + 1] : count;
			graphics.draw(pipeline, buffers, offsets, indices, 0, 6, first, last - first, textures, samplings, p.uniforms);
			Performance.countDraw(6, last - first);
		}
		empty();
	}

	// Draws the quads added since the last flush, a run a draw, and starts again empty.
	function flush():Void {
		if (count == 0)
			return;
		append();
		for (i in 0...runCount) {
			var p = runPrograms[i] == 1 ? useDistanceProgram() : useProgram();
			writeView(p);
			textures[0] = runTextures[i];
			samplings[0] = cast runSamplings[i];
			var first = runFirsts[i],
				last = i + 1 < runCount ? runFirsts[i + 1] : count;
			graphics.draw(pipelineOf(runPrograms[i]), buffers, offsets, indices, 0, 6, first, last - first, textures, samplings, p.uniforms);
			Performance.countDraw(6, last - first);
		}
		empty();
	}

	// The runs forgotten after a flush.
	function empty():Void {
		count = 0;
		runCount = 0;
		lastTexture = lastSampling = lastProgram = -1;
	}

	// The records added since the last flush appended to the stream buffer, and the buffers a draw reads set: the quad's corner numbers
	// (created at the first flush) and the records at their offset.
	function append():Void {
		var bytes = count * RECORD_BYTES;
		// A buffer too small for this flush is replaced by a larger one, retired until the frame has ended.
		if (appended + bytes > capacity) {
			if (buffer != 0)
				retired.push(buffer);
			capacity = Std.int(Math.max(bytes, capacity * 2));
			capacity = (capacity + 3) & ~3;
			buffer = graphics.createBuffer(capacity);
			appended = 0;
		}
		appended += bytes;
		useCorners();
		var offset = graphics.appendBuffer(buffer, records, bytes);
		buffers[0] = corners;
		buffers[1] = buffer;
		offsets[1] = offset;
	}

	// The quad's corner numbers and its indices, created at their first use.
	inline function useCorners():Void {
		if (corners == 0) {
			var numbers = Bytes.alloc(16);
			for (c in 0...4)
				numbers.setFloat(c * 4, c);
			corners = graphics.createStaticBuffer(numbers, 16, false);
			var order = Bytes.alloc(24);
			for (k => i in [0, 1, 2, 0, 2, 3])
				order.setInt32(k * 4, i);
			indices = graphics.createStaticBuffer(order, 24, true);
		}
	}

	// The pipeline of a program (0 the quads', 1 the distance field's), blended by alpha, created at its first use.
	function pipelineOf(programIndex:Int):Int {
		var handle = pipelines[programIndex];
		if (handle == 0)
			handle = pipelines[programIndex] = createPipeline(programIndex == 0 ? useProgram() : useDistanceProgram(), Blend.ALPHA);
		return handle;
	}

	// The image batches' shader: batch.vert over quad.frag, linked by the first image batch.
	static function batchShader():Shader
		return Shader.compile("shaders/batch.vert", "shaders/quad.frag");

	// The image batches' program, created on its first use.
	function useBatchProgram():Program {
		if (batchProgram == null)
			batchProgram = new Program(graphics, batchShader());
		return batchProgram;
	}

	// The program, created on its first use.
	function useProgram():Program {
		if (program == null)
			program = new Program(graphics, shader());
		return program;
	}

	// The distance-field program, created at its first run.
	function useDistanceProgram():Program {
		if (distanceProgram == null)
			distanceProgram = new Program(graphics, distanceShader());
		return distanceProgram;
	}

	// The view written into a program's quadView.
	function writeView(p:Program):Void {
		var block = p.blockOf("quadView"), at = p.offsetOf("quadView");
		block.setFloat(at, viewScaleX);
		block.setFloat(at + 4, viewScaleY);
		block.setFloat(at + 8, viewOffsetX);
		block.setFloat(at + 12, viewOffsetY);
	}

	// A program's pipeline: the corner numbers, then the records as instances, blended over the view, without depth.
	function createPipeline(p:Program, blend:Blend):Int {
		var s = p.shader;
		return graphics.createPipeline({
			shader: p.handle,
			buffers: [
				{stride: 4, instanced: false, attributes: [{slot: s.getAttribute("quadCorner").slot, format: Float1, offset: 0}]},
				{
					stride: RECORD_BYTES,
					instanced: true,
					attributes: [
						{slot: s.getAttribute("quadCornersAb").slot, format: Float4, offset: 0},
						{slot: s.getAttribute("quadCornersCd").slot, format: Float4, offset: 16},
						{slot: s.getAttribute("quadRegion").slot, format: Float4, offset: 32},
						{slot: s.getAttribute("quadColor").slot, format: UByte4Norm, offset: 48}
					]
				}
			],
			primitive: Triangles,
			indexed: true,
			blend: blend,
			depthTest: Off,
			depthWrite: false,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ClipScale,
			flipBlockSlot: p.placeOf("clipScale").blockSlot,
			flipOffset: p.placeOf("clipScale").offset
		});
	}

	// After a lost context: the static buffers and the white texture are created again at their next use. The stream buffer, the
	// program and its pipelines are created again by the platform under their handles.
	function restored():Void {
		corners = indices = 0;
		whiteTexture = 0;
	}
}
