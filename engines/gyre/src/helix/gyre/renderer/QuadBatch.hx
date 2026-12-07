package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** Gyre's quad batch: the UI's rectangles, and later its glyphs and `Sprite3d`, each a 52-byte record of its four corners, its region of
	a texture and its color, drawn as instances of one quad. Consecutive quads of one texture and one sampling are one run, and a run is
	one draw. The records of a frame are appended to one stream buffer. Cribbed from helix-raylib's `Frame` (its sprite runs) and
	`shaders/sprite.vs`. */
@:noCompletion
@:allow(helix.gyre)
class QuadBatch {
	// A record's bytes: four corners' x and y, the region's u0, v0, u1 and v1 as floats, and the color as four bytes.
	static inline final RECORD_BYTES = 52;

	final graphics:IGraphics;
	var records = Bytes.alloc(RECORD_BYTES * 256);
	var count = 0;
	// The runs: each one's texture, sampling, first record and record count.
	final runTextures:Array<Int> = [];
	final runSamplings:Array<Int> = [];
	final runFirsts:Array<Int> = [];
	final runCounts:Array<Int> = [];
	var runCount = 0;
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
	// The uniform block quadView is written to, and its offset.
	var viewBlock:Null<Bytes> = null;
	var viewOffset = 0;
	final textures = [0];
	final samplings:Array<Sampling> = [Sampling.LINEAR];
	final buffers = [0, 0];
	final offsets = [0, 0];

	function new(graphics:IGraphics) {
		this.graphics = graphics;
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

	// Starts the quads drawn in a view: a rectangle of design pixels (from left, top, of width by height) drawn over the pass's
	// viewport. The buffers a larger one replaced are disposed.
	function begin(left:Float, top:Float, width:Float, height:Float):Void {
		for (b in retired)
			graphics.disposeBuffer(b);
		retired.resize(0);
		appended = 0;
		useProgram();
		viewBlock.setFloat(viewOffset, 2 / width);
		viewBlock.setFloat(viewOffset + 4, -2 / height);
		viewBlock.setFloat(viewOffset + 8, -1 - 2 * left / width);
		viewBlock.setFloat(viewOffset + 12, 1 + 2 * top / height);
	}

	// Adds a quad of a texture's region, its corners at left, top, right and bottom in design pixels, multiplied by a color,
	// 0xAARRGGBB, with its alpha multiplied by opacity.
	function add(texture:Int, sampling:Sampling, left:Float, top:Float, right:Float, bottom:Float, u0:Float, v0:Float, u1:Float, v1:Float, color:Int,
			opacity:Float):Void {
		var alpha = Math.round((color >>> 24) * opacity);
		if (alpha <= 0)
			return;
		if (runCount == 0 || runTextures[runCount - 1] != texture || runSamplings[runCount - 1] != (sampling : Int)) {
			runTextures[runCount] = texture;
			runSamplings[runCount] = sampling;
			runFirsts[runCount] = count;
			runCounts[runCount] = 0;
			runCount++;
		}
		runCounts[runCount - 1]++;
		var at = count * RECORD_BYTES;
		if (at + RECORD_BYTES > records.length) {
			var grown = Bytes.alloc(records.length * 2);
			grown.blit(0, records, 0, at);
			records = grown;
		}
		var r = records;
		// The corners in raylib's order: the top left, the bottom left, the bottom right, the top right.
		r.setFloat(at, left);
		r.setFloat(at + 4, top);
		r.setFloat(at + 8, left);
		r.setFloat(at + 12, bottom);
		r.setFloat(at + 16, right);
		r.setFloat(at + 20, bottom);
		r.setFloat(at + 24, right);
		r.setFloat(at + 28, top);
		r.setFloat(at + 32, u0);
		r.setFloat(at + 36, v0);
		r.setFloat(at + 40, u1);
		r.setFloat(at + 44, v1);
		r.set(at + 48, (color >> 16) & 0xff);
		r.set(at + 49, (color >> 8) & 0xff);
		r.set(at + 50, color & 0xff);
		r.set(at + 51, alpha > 255 ? 255 : alpha);
		count++;
	}

	// Draws the quads added since the last flush, a run a draw, and starts again empty.
	function flush():Void {
		if (count == 0)
			return;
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
		var offset = graphics.appendBuffer(buffer, records, bytes);
		var p = useProgram();
		var pipeline = p.pipeline(0, createPipeline);
		buffers[0] = corners;
		buffers[1] = buffer;
		offsets[1] = offset;
		for (i in 0...runCount) {
			textures[0] = runTextures[i];
			samplings[0] = cast runSamplings[i];
			graphics.draw(pipeline, buffers, offsets, indices, 0, 6, runFirsts[i], runCounts[i], textures, samplings, p.uniforms);
		}
		count = 0;
		runCount = 0;
	}

	// The program, created on its first use.
	function useProgram():Program {
		if (program == null) {
			program = new Program(graphics, shader());
			viewBlock = program.blockOf("quadView");
			viewOffset = program.offsetOf("quadView");
		}
		return program;
	}

	// The pipeline: the corner numbers, then the records as instances, blended over the view by their alpha, without depth.
	function createPipeline(shaderHandle:Int):Int {
		var s = program.shader;
		return graphics.createPipeline({
			shader: shaderHandle,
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
			blend: Blend.ALPHA,
			depthTest: Off,
			depthWrite: false,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: None
		});
	}

	// After a lost context: the static buffers and the white texture are created again at their next use. The stream buffer, the
	// program and its pipelines are created again by the platform under their handles.
	function restored():Void {
		corners = indices = 0;
		whiteTexture = 0;
	}
}
