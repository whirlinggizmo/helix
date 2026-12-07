import haxe.io.Bytes;
import helix.platform.*;

/** Stands in for the GPU in Gyre's renderer tests, as `RecordingGraphics` does, and draws the quad batch's runs into pixels the test
	reads back (`readPixels(0)`): the screen cleared to its color, then each draw's instances, its records' corners placed through its
	`quadView` uniform into the viewport, each pixel whose centre a quad covers set to the texel nearest it multiplied by the record's
	color, blended by its alpha. A quad's corners are read as a rectangle, as the UI's are. A program whose fragment stage reads `fwidth`
	(the distance-field program) draws a texel whose alpha is at least a half as opaque, and one below it as clear, a distance field's edge
	at its outline. */
class PixelGraphics extends RecordingGraphics {
	// The texels of each texture created, by handle: its top level.
	final texels = new Map<Int, {width:Int, height:Int, pixels:Bytes}>();
	// The frame's pixels, RGBA8 with rows top first, and its size.
	var frame:Bytes = Bytes.alloc(4);
	var frameWidth = 1;
	var frameHeight = 1;
	// The viewport, in framebuffer pixels from the bottom left.
	var viewportX = 0;
	var viewportY = 0;
	var viewportWidth = 1;
	var viewportHeight = 1;

	/** Creates the stand-in. */
	public function new() {
		super();
	}

	override public function createTexture(width:Int, height:Int, levels:Array<Bytes>, format:TextureFormat = Rgba8):Int {
		var handle = super.createTexture(width, height, levels, format);
		texels.set(handle, {width: width, height: height, pixels: levels[0]});
		return handle;
	}

	override public function beginFrame(width:Int, height:Int, clearColor:Int):Void {
		super.beginFrame(width, height, clearColor);
		frameWidth = width;
		frameHeight = height;
		frame = Bytes.alloc(width * height * 4);
		for (i in 0...width * height) {
			frame.set(i * 4, (clearColor >> 16) & 0xff);
			frame.set(i * 4 + 1, (clearColor >> 8) & 0xff);
			frame.set(i * 4 + 2, clearColor & 0xff);
			frame.set(i * 4 + 3, (clearColor >>> 24) & 0xff);
		}
		applyViewport(0, 0, width, height);
		log.pop();
	}

	override public function applyViewport(x:Int, y:Int, w:Int, h:Int):Void {
		super.applyViewport(x, y, w, h);
		viewportX = x;
		viewportY = y;
		viewportWidth = w;
		viewportHeight = h;
	}

	override public function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int,
			firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<Bytes>>):Void {
		super.draw(pipeline, buffers, bufferOffsets, indexBuffer, firstElementIndex, elementCount, firstInstanceIndex, instanceCount, textures, samplings,
			uniforms);
		var d = draws[draws.length - 1];
		var view = quadView(d.pipeline.shader, uniforms);
		var texture = texels.get(textures[0]);
		var distance = shaders.get(d.pipeline.shader).glsl300es.fragment.indexOf("fwidth") >= 0;
		var base = d.bufferOffsets.length > 1 ? d.bufferOffsets[1] : 0;
		for (i in 0...instanceCount) {
			var at = base + (firstInstanceIndex + i) * 52;
			var r = d.instances;
			fill(toPixelX(r.getFloat(at), view), toPixelY(r.getFloat(at + 4), view), toPixelX(r.getFloat(at + 16), view), toPixelY(r.getFloat(at + 20), view),
				r.getFloat(at + 32), r.getFloat(at + 36), r.getFloat(at + 40), r.getFloat(at + 44), texture, r.get(at + 48), r.get(at + 49), r.get(at + 50),
				r.get(at + 51), distance);
		}
	}

	override public function readPixels(handle:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void {
		if (handle != 0) {
			failed("only the frame is read here");
			return;
		}
		read(frame, frameWidth, frameHeight);
	}

	/** Returns the frame's pixel at a place, `0xAARRGGBB`.

		@param x  The pixel's column, from the left.
		@param y  The pixel's row, from the top.
		@return  The color. */
	public function pixelAt(x:Int, y:Int):Int {
		var at = (y * frameWidth + x) * 4;
		return (frame.get(at + 3) << 24) | (frame.get(at) << 16) | (frame.get(at + 1) << 8) | frame.get(at + 2);
	}

	// The program's quadView: its scale and offset from design pixels to clip space.
	function quadView(shader:Int, uniforms:Array<Null<Bytes>>):Array<Float> {
		for (block in shaders.get(shader).uniformBlocks)
			for (member in block.members)
				if (member.glslName == "quadView") {
					var bytes = uniforms[block.stage == "fragment" ? 4 + block.slot : block.slot];
					return [for (k in 0...4) bytes.getFloat(member.offset + k * 4)];
				}
		throw "the program doesn't declare quadView";
	}

	// A design x placed in the viewport, in framebuffer pixels from the left.
	function toPixelX(x:Float, view:Array<Float>):Float
		return viewportX + (x * view[0] + view[2] + 1) / 2 * viewportWidth;

	// A design y placed in the viewport, in framebuffer pixels from the top.
	function toPixelY(y:Float, view:Array<Float>):Float
		return frameHeight - (viewportY + (y * view[1] + view[3] + 1) / 2 * viewportHeight);

	// The pixels whose centres a rectangle covers, the nearest texel multiplied by the color, blended by its alpha.
	function fill(left:Float, top:Float, right:Float, bottom:Float, u0:Float, v0:Float, u1:Float, v1:Float, texture:{width:Int, height:Int, pixels:Bytes},
			red:Int, green:Int, blue:Int, alpha:Int, distance:Bool):Void {
		var firstRow = Std.int(Math.max(0, Math.floor(top))),
			lastRow = Std.int(Math.min(frameHeight, Math.ceil(bottom)));
		var firstColumn = Std.int(Math.max(0, Math.floor(left))),
			lastColumn = Std.int(Math.min(frameWidth, Math.ceil(right)));
		for (py in firstRow...lastRow)
			for (px in firstColumn...lastColumn) {
				var cx = px + .5, cy = py + .5;
				if (cx < left || cx >= right || cy < top || cy >= bottom)
					continue;
				var u = u0 + (cx - left) / (right - left) * (u1 - u0),
					v = v0 + (cy - top) / (bottom - top) * (v1 - v0);
				var tx = Std.int(Math.min(texture.width - 1, Math.max(0, Math.floor(u * texture.width))));
				var ty = Std.int(Math.min(texture.height - 1, Math.max(0, Math.floor(v * texture.height))));
				var t = (ty * texture.width + tx) * 4;
				var texelAlpha = texture.pixels.get(t + 3);
				if (distance)
					texelAlpha = texelAlpha >= 128 ? 255 : 0;
				var a = texelAlpha * alpha / (255 * 255);
				var at = (py * frameWidth + px) * 4;
				for (c in 0...3) {
					var source = texture.pixels.get(t + c) * [red, green, blue][c] / 255;
					frame.set(at + c, Math.round(source * a + frame.get(at + c) * (1 - a)));
				}
				frame.set(at + 3, Math.round(255 * a + frame.get(at + 3) * (1 - a)));
			}
	}
}
