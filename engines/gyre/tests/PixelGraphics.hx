import haxe.io.Bytes;
import helix.platform.*;

/** Stands in for the GPU in Gyre's renderer tests, as `RecordingGraphics` does, and draws the quad batch's runs into pixels the test
	reads back (`readPixels(0)`): the screen cleared to its color, then each draw's instances, its records' corners placed through its
	`quadView` uniform into the viewport, each pixel whose centre a quad covers set to the texel nearest it multiplied by the record's
	color, blended by its alpha. An image batch's records (`batch.vert`, a program declaring `batchAnchor`) are read as the quads they
	place (`quadOf`), through the batch's axes (`batchAxes`): a 2D layer's batch turned or scaled by its node is drawn as the
	parallelograms its quads are. A quad whose corners are a rectangle is filled as the UI's are, and any other quad, a 2D layer's turned or scaled
	sprite, as the parallelogram of its first, second and fourth corners: each pixel whose centre it covers is set to the texel its
	region maps there. A quad that isn't a parallelogram, a 2D layer's shape, is filled as the GPU fills it: the triangle of its first,
	second and third corners and the triangle of its first, third and fourth, a centre on an edge the two share covered once. A program whose fragment stage reads `fwidth`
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
		var view = uniform4(d.pipeline.shader, uniforms, "quadView");
		if (view == null)
			throw "the program doesn't declare quadView";
		var texture = texels.get(textures[0]);
		var distance = shaders.get(d.pipeline.shader).glsl300es.fragment.indexOf("fwidth") >= 0;
		for (i in 0...instanceCount) {
			var q = quadOf(draws.length - 1, i);
			var f = q.floats, c = q.color;
			if (f[2] == f[0] && f[6] == f[4] && f[3] == f[5] && f[7] == f[1])
				fill(toPixelX(f[0], view), toPixelY(f[1], view), toPixelX(f[4], view), toPixelY(f[5], view), f[8], f[9], f[10], f[11], texture, c[0], c[1],
					c[2], c[3], distance);
			else if (Math.abs(f[0] + f[4] - f[2] - f[6]) < 1e-3 && Math.abs(f[1] + f[5] - f[3] - f[7]) < 1e-3)
				fillParallelogram(toPixelX(f[0], view), toPixelY(f[1], view), toPixelX(f[2], view), toPixelY(f[3], view), toPixelX(f[6], view),
					toPixelY(f[7], view), f[8], f[9], f[10], f[11], texture, c[0], c[1], c[2], c[3]);
			else {
				// Any other quad, a 2D layer's shape, as the GPU draws it: the triangles of its first, second and third corners and of its
				// first, third and fourth, each corner's texture coordinates as quad.vert assigns them.
				var xs = [for (k in 0...4) toPixelX(f[k * 2], view)],
					ys = [for (k in 0...4) toPixelY(f[k * 2 + 1], view)];
				var us = [f[8], f[8], f[10], f[10]],
					vs = [f[9], f[11], f[11], f[9]];
				for (corners in [[0, 1, 2], [0, 2, 3]])
					fillTriangle([for (k in corners) xs[k]], [for (k in corners) ys[k]], [for (k in corners) us[k]], [for (k in corners) vs[k]], texture,
						c[0], c[1], c[2], c[3]);
			}
		}
	}

	/** Returns a quad a draw drew: its 12 floats, the corners in raylib's order (the top left, the bottom left, the bottom right and the
		top right) and its region's u0, v0, u1 and v1, then its color as the bytes red, green, blue and alpha. A quad batch's record contains
		them as they are; an image batch's (`batch.vert`) is read as the shader places it: its position, size and turn about the anchor,
		through `batchAxes`, its region in texels scaled by `batchAnchor`. The batch's move is in `quadView`, which the corners are drawn
		through.

		@param drawIndex  The draw's index in `draws`.
		@param quadIndex  The quad's index in the draw, from its first instance.
		@return  The floats and the color. */
	public function quadOf(drawIndex:Int, quadIndex:Int):{floats:Array<Float>, color:Array<Int>} {
		var d = draws[drawIndex];
		var r = d.instances;
		var anchor = uniform4(d.pipeline.shader, d.uniforms, "batchAnchor");
		var base = d.bufferOffsets.length > 1 ? d.bufferOffsets[1] : 0;
		if (anchor == null) {
			var at = base + (d.firstInstance + quadIndex) * 52;
			return {floats: [for (k in 0...12) r.getFloat(at + k * 4)], color: [for (k in 0...4) r.get(at + 48 + k)]};
		}
		var at = base + (d.firstInstance + quadIndex) * 32;
		var x = r.getFloat(at),
			y = r.getFloat(at + 4),
			w = r.getFloat(at + 8),
			h = r.getFloat(at + 12),
			turn = r.getFloat(at + 16);
		var c = Math.cos(turn), s = Math.sin(turn);
		var axes = uniform4(d.pipeline.shader, d.uniforms, "batchAxes");
		var floats = [];
		for (across in [[0, 0], [0, 1], [1, 1], [1, 0]]) {
			var ox = (across[0] - anchor[0]) * w,
				oy = (across[1] - anchor[1]) * h;
			var cornerX = x + ox * c - oy * s, cornerY = y + ox * s + oy * c;
			floats.push(axes == null ? cornerX : cornerX * axes[0] + cornerY * axes[2]);
			floats.push(axes == null ? cornerY : cornerX * axes[1] + cornerY * axes[3]);
		}
		var left = r.getUInt16(at + 20),
			top = r.getUInt16(at + 22),
			width = r.getUInt16(at + 24),
			height = r.getUInt16(at + 26);
		floats.push(left / 65535 * anchor[2]);
		floats.push(top / 65535 * anchor[3]);
		floats.push((left + width) / 65535 * anchor[2]);
		floats.push((top + height) / 65535 * anchor[3]);
		return {floats: floats, color: [for (k in 0...4) r.get(at + 28 + k)]};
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

	// A vec4 uniform's values in a draw's uniforms (quadView: the scale and offset from design pixels to clip space), or null when the
	// program doesn't declare it.
	function uniform4(shader:Int, uniforms:Array<Null<Bytes>>, name:String):Null<Array<Float>> {
		for (block in shaders.get(shader).uniformBlocks)
			for (member in block.members)
				if (member.glslName == name) {
					var bytes = uniforms[block.stage == "fragment" ? 4 + block.slot : block.slot];
					return [for (k in 0...4) bytes.getFloat(member.offset + k * 4)];
				}
		return null;
	}

	// A design x placed in the viewport, in framebuffer pixels from the left.
	function toPixelX(x:Float, view:Array<Float>):Float
		return viewportX + (x * view[0] + view[2] + 1) / 2 * viewportWidth;

	// A design y placed in the viewport, in framebuffer pixels from the top.
	function toPixelY(y:Float, view:Array<Float>):Float
		return frameHeight - (viewportY + (y * view[1] + view[3] + 1) / 2 * viewportHeight);

	// The pixels whose centres a parallelogram covers, from its first corner (the region's u0, v0) along its edge to its fourth corner (u1,
	// v0) and its edge to its second corner (u0, v1), each the region's texel there multiplied by the color, blended by its alpha.
	function fillParallelogram(ax:Float, ay:Float, bx:Float, by:Float, dx:Float, dy:Float, u0:Float, v0:Float, u1:Float, v1:Float,
			texture:{width:Int, height:Int, pixels:Bytes}, red:Int, green:Int, blue:Int, alpha:Int):Void {
		var acrossX = dx - ax,
			acrossY = dy - ay,
			downX = bx - ax,
			downY = by - ay;
		var determinant = acrossX * downY - acrossY * downX;
		if (determinant == 0)
			return;
		var cx = dx + downX, cy = dy + downY;
		var firstRow = Std.int(Math.max(0, Math.floor(Math.min(Math.min(ay, by), Math.min(cy, dy))))),
			lastRow = Std.int(Math.min(frameHeight, Math.ceil(Math.max(Math.max(ay, by), Math.max(cy, dy)))));
		var firstColumn = Std.int(Math.max(0, Math.floor(Math.min(Math.min(ax, bx), Math.min(cx, dx))))),
			lastColumn = Std.int(Math.min(frameWidth, Math.ceil(Math.max(Math.max(ax, bx), Math.max(cx, dx)))));
		for (py in firstRow...lastRow)
			for (px in firstColumn...lastColumn) {
				var rx = px + .5 - ax, ry = py + .5 - ay;
				var s = (rx * downY - ry * downX) / determinant,
					t = (acrossX * ry - acrossY * rx) / determinant;
				if (s < 0 || s >= 1 || t < 0 || t >= 1)
					continue;
				var u = u0 + s * (u1 - u0), v = v0 + t * (v1 - v0);
				var tx = Std.int(Math.min(texture.width - 1, Math.max(0, Math.floor(u * texture.width))));
				var ty = Std.int(Math.min(texture.height - 1, Math.max(0, Math.floor(v * texture.height))));
				var texel = (ty * texture.width + tx) * 4;
				var a = texture.pixels.get(texel + 3) * alpha / (255 * 255);
				var at = (py * frameWidth + px) * 4;
				for (c in 0...3) {
					var source = texture.pixels.get(texel + c) * [red, green, blue][c] / 255;
					frame.set(at + c, Math.round(source * a + frame.get(at + c) * (1 - a)));
				}
				frame.set(at + 3, Math.round(255 * a + frame.get(at + 3) * (1 - a)));
			}
	}

	// The pixels whose centres a triangle covers, each the texel its corners' texture coordinates interpolate to there, multiplied by the
	// color, blended by its alpha. A centre on an edge is covered by one triangle of two sharing the edge: the top and left edges', as the
	// GPU's rule, so the two triangles of a quad don't blend twice along their shared edge.
	function fillTriangle(xs:Array<Float>, ys:Array<Float>, us:Array<Float>, vs:Array<Float>, texture:{width:Int, height:Int, pixels:Bytes}, red:Int,
			green:Int, blue:Int, alpha:Int):Void {
		var area = (xs[1] - xs[0]) * (ys[2] - ys[0]) - (xs[2] - xs[0]) * (ys[1] - ys[0]);
		if (area == 0)
			return;
		// Counter-clockwise in pixels, whose rows grow downward, so each edge's function is positive inside.
		if (area < 0) {
			xs = [xs[0], xs[2], xs[1]];
			ys = [ys[0], ys[2], ys[1]];
			us = [us[0], us[2], us[1]];
			vs = [vs[0], vs[2], vs[1]];
			area = -area;
		}
		var firstRow = Std.int(Math.max(0, Math.floor(Math.min(ys[0], Math.min(ys[1], ys[2]))))),
			lastRow = Std.int(Math.min(frameHeight, Math.ceil(Math.max(ys[0], Math.max(ys[1], ys[2])))));
		var firstColumn = Std.int(Math.max(0, Math.floor(Math.min(xs[0], Math.min(xs[1], xs[2]))))),
			lastColumn = Std.int(Math.min(frameWidth, Math.ceil(Math.max(xs[0], Math.max(xs[1], xs[2])))));
		for (py in firstRow...lastRow)
			for (px in firstColumn...lastColumn) {
				var cx = px + .5, cy = py + .5;
				var weights = [0., 0., 0.];
				var inside = true;
				for (k in 0...3) {
					// The edge opposite corner k, from corner k + 1 to corner k + 2.
					var ax = xs[(k + 1) % 3],
						ay = ys[(k + 1) % 3],
						bx = xs[(k + 2) % 3],
						by = ys[(k + 2) % 3];
					var e = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
					var topLeft = (by == ay && bx < ax) || by > ay;
					if (e < 0 || (e == 0 && !topLeft)) {
						inside = false;
						break;
					}
					weights[k] = e / area;
				}
				if (!inside)
					continue;
				var u = weights[0] * us[0] + weights[1] * us[1] + weights[2] * us[2],
					v = weights[0] * vs[0] + weights[1] * vs[1] + weights[2] * vs[2];
				var tx = Std.int(Math.min(texture.width - 1, Math.max(0, Math.floor(u * texture.width))));
				var ty = Std.int(Math.min(texture.height - 1, Math.max(0, Math.floor(v * texture.height))));
				var texel = (ty * texture.width + tx) * 4;
				var a = texture.pixels.get(texel + 3) * alpha / (255 * 255);
				var at = (py * frameWidth + px) * 4;
				for (c in 0...3) {
					var source = texture.pixels.get(texel + c) * [red, green, blue][c] / 255;
					frame.set(at + c, Math.round(source * a + frame.get(at + c) * (1 - a)));
				}
				frame.set(at + 3, Math.round(255 * a + frame.get(at + 3) * (1 - a)));
			}
	}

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
