package helix.gyre;

import haxe.io.Bytes;
import helix.gyre.renderer.GpuImages;
import helix.gyre.renderer.QuadBatch;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.images.ImageData;

/** Represents many quads of one image drawn together, for more quads than a node each can draw: bullets, sparks, a crowd.

	The batch is placed, anchored, shown and parented as any UI node, and its quads are drawn at the node's place in the UI's order, in
	their own order. A quad is placed in design pixels from the node's top left, and isn't clipped to the node's rectangle. `hovered`
	reads the node's rectangle, not the quads, and the quads don't receive input.

	`quadCount` is set first, then each quad's values are written at its index in the batch's arrays: `positions`, and `sizes`,
	`rotations`, `regions` and `tints` when the quads differ in them. The arrays are the batch's own and are written in place, each
	frame if the quads move. Every quad is written into the frame's quads while the batch is visible, unless `isStatic` is set.

	The batch uses its image's resource while the image is assigned, and the use ends when the batch is disposed. While its image loads,
	the batch isn't drawn. After the image's load failed, every quad is drawn solid magenta.

	```haxe
	var sparks = ui.add(new UiImageBatch(resources.loadImageData("spark.png")));
	sparks.quadCount = 100;
	var positions = sparks.positions;
	for (i in 0...100) {
		positions[i * 2] = i * 8;
		positions[i * 2 + 1] = 40;
	}
	``` */
class UiImageBatch extends UiNode {
	/** Creates a batch without quads.

		@param imageHandle  The image every quad draws a region of. */
	public function new(imageHandle:ResourceHandle<ImageData>) {
		super();
		UiPass.install();
		this.imageHandle = imageHandle;
	}

	/** Gets or sets the image every quad draws a region of. With `ResourceHandle.none` the batch isn't drawn. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets how many quads are drawn, 0 or more. 0 by default.

		Raising the count adds quads at their defaults: at 0, 0, the size of their region, the whole image, unturned and white. Lowering
		it drops the quads past it. The arrays grow by doubling and don't shrink until `trim` is called, so setting the count each frame
		doesn't allocate once the arrays are large enough.

		_Note that the arrays are replaced when the count grows past their capacity. An array read before is then read again from its
		field._ */
	public var quadCount(default, set):Int = 0;

	/** Gets the quads' positions in design pixels from the node's top left, two values a quad: x, then y. Each quad's pivot is
		placed at its position. Quad `i`'s x is at index `i * 2`. Written in place. 0, 0 by default. */
	public var positions(default, null):Array<Float> = [];

	/** Gets the quads' sizes in design pixels, two values a quad: the width, then the height. Written in place. 0 by default.

		A width or height of 0 is the region's width or height. A negative width or height mirrors the quad about its pivot. Before
		the first read of `sizes`, every quad is the size of its region. */
	public var sizes(get, never):Array<Float>;

	/** Gets the quads' turns about their pivots in radians, one value a quad, clockwise on the screen. Written in place. 0 by default.

		Before the first read of `rotations`, every quad is unturned. */
	public var rotations(get, never):Array<Float>;

	/** Gets the regions of the image the quads draw, in the image's pixels, four values a quad: the left, the top, the width and the
		height. Written in place. 0 by default.

		A region of 0 width or 0 height is the whole image. Before the first read of `regions`, every quad draws the whole image. */
	public var regions(get, never):Array<Int>;

	/** Gets the colors the quads' images are multiplied by, `0xAARRGGBB`, one value a quad. Written in place. White by default.

		Before the first read of `tints`, every quad is white. */
	public var tints(get, never):Array<Int>;

	/** Gets or sets the point of every quad placed at its position, as a fraction of the quad's width from its left. 0.5 by default,
		the middle. The quad turns about the same point. */
	public var pivotX:Float = .5;

	/** Gets or sets the point of every quad placed at its position, as a fraction of the quad's height from its top. 0.5 by default,
		the middle. The quad turns about the same point. */
	public var pivotY:Float = .5;

	/** Gets or sets how every quad is combined with what's drawn behind it. `Alpha` by default.

		An `Alpha` batch is drawn in one draw with the UI nodes beside it that draw the same image. An `Add` or `Opaque` batch is a draw of
		its own. */
	public var blend(default, set):BlendMode = Alpha;

	/** Gets or sets a value indicating whether the quads are written to the GPU only after `invalidate` is called. False by default.

		A static batch's quads are written once, then drawn from the GPU's copy each frame, for quads that don't move, such as a tiled
		floor. The quads are written again after `invalidate`, and after `quadCount`, `imageHandle`, the pivot or the opacity they are
		drawn at changes. Moving the node or its parents doesn't write them again. */
	public var isStatic(default, set):Bool = false;

	/** Requests that a static batch's quads be written again at the next frame, after its arrays were written. A batch that isn't
		static is written every frame, and the call is ignored. */
	public function invalidate():Void {
		if (refused("invalidate"))
			return;
		written = false;
	}

	/** Shrinks the arrays to `quadCount` quads, releasing the memory a larger count used.

		_Note that the arrays are replaced. An array read before is then read again from its field._ */
	public function trim():Void {
		if (refused("trim"))
			return;
		capacity = quadCount;
		positions = resized(positions, capacity * 2, 0);
		if (sizesRead)
			sizeValues = resized(sizeValues, capacity * 2, 0);
		if (rotationsRead)
			rotationValues = resized(rotationValues, capacity, 0);
		if (regionsRead)
			regionValues = resizedInts(regionValues, capacity * 4, 0);
		if (tintsRead)
			tintValues = resizedInts(tintValues, capacity, WHITE);
	}

	// A quad's record in the quad batch: 13 words, its corners' 8 floats, its region's 4 and its color.
	static inline final RECORD_WORDS = 13;
	static inline final WHITE = 0xffffffff;
	static inline final MAGENTA = 0xffff00ff;

	// The quads the arrays have room for.
	var capacity = 0;
	// The arrays read by sizes, rotations, regions and tints, each empty until its first read, and whether it was read. An array that
	// wasn't read isn't read by the draw: its quads are drawn at its default.
	var sizeValues:Array<Float> = [];
	var rotationValues:Array<Float> = [];
	var regionValues:Array<Int> = [];
	var tintValues:Array<Int> = [];
	var sizesRead = false;
	var rotationsRead = false;
	var regionsRead = false;
	var tintsRead = false;
	// The blend as the draw reads it: 0 by alpha, 1 added, 2 opaque, as QuadBatch's pipelines are keyed.
	var blendState = 0;

	// The image's texture and size retained while the GPU copies' version is resolvedVersion: -1 until the first draw, and after the
	// image changes. resolvedFailed is whether the image's load failed: its quads are drawn magenta from the white texture, and the image
	// is resolved again each frame, as a hot reload may deliver it. resolvedChanges counts the resolves that changed any of them.
	var resolvedVersion = -1;
	var resolvedChanges = 0;
	var resolvedTexture = 0;
	var resolvedFailed = false;
	var imageWidth = 0;
	var imageHeight = 0;

	// A static batch's GPU copy of its records: a static buffer, 0 without one, the graphics it was created on and the lost contexts
	// counted then (restoredCount), and the values its records were written with. written is false until the records are written, and
	// after invalidate or a change to the count, the image or the blend's records.
	var staticBuffer = 0;
	var staticGraphics:Null<IGraphics> = null;
	var staticRestores = 0;
	var written = false;
	var writtenPivotX = 0.;
	var writtenPivotY = 0.;
	var writtenOpacity = 0.;
	var writtenChanges = -1;

	// The lost contexts counted, so a static batch's buffer from before one is created again and not disposed; and the renderer whose
	// lost contexts it counts.
	static var restoredCount = 0;
	static var countedRenderer:Null<Renderer>;

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		resolvedVersion = -1;
		written = false;
		Resources.endObjectUse(old);
		return value;
	}

	function set_quadCount(value:Int):Int {
		if (refused("quadCount"))
			return quadCount;
		if (value < 0)
			value = 0;
		if (value > capacity)
			grow(value);
		// The quads added are set to their defaults, in the arrays that were read.
		for (i in quadCount...value) {
			positions[i * 2] = 0;
			positions[i * 2 + 1] = 0;
			if (sizesRead) {
				sizeValues[i * 2] = 0;
				sizeValues[i * 2 + 1] = 0;
			}
			if (rotationsRead)
				rotationValues[i] = 0;
			if (regionsRead)
				for (k in 0...4)
					regionValues[i * 4 + k] = 0;
			if (tintsRead)
				tintValues[i] = WHITE;
		}
		if (value != quadCount)
			written = false;
		return quadCount = value;
	}

	function set_blend(value:BlendMode):BlendMode {
		blendState = value == Alpha ? 0 : value == Add ? 1 : 2;
		return blend = value;
	}

	function set_isStatic(value:Bool):Bool {
		written = false;
		return isStatic = value;
	}

	function get_sizes():Array<Float> {
		if (!sizesRead) {
			sizesRead = true;
			sizeValues = resized(sizeValues, capacity * 2, 0);
		}
		return sizeValues;
	}

	function get_rotations():Array<Float> {
		if (!rotationsRead) {
			rotationsRead = true;
			rotationValues = resized(rotationValues, capacity, 0);
		}
		return rotationValues;
	}

	function get_regions():Array<Int> {
		if (!regionsRead) {
			regionsRead = true;
			regionValues = resizedInts(regionValues, capacity * 4, 0);
		}
		return regionValues;
	}

	function get_tints():Array<Int> {
		if (!tintsRead) {
			tintsRead = true;
			tintValues = resizedInts(tintValues, capacity, WHITE);
		}
		return tintValues;
	}

	// The arrays grown to contain a number of quads, the capacity doubled until it does.
	function grow(quadCount:Int):Void {
		var grown = capacity < 8 ? 8 : capacity;
		while (grown < quadCount)
			grown *= 2;
		capacity = grown;
		positions = resized(positions, capacity * 2, 0);
		if (sizesRead)
			sizeValues = resized(sizeValues, capacity * 2, 0);
		if (rotationsRead)
			rotationValues = resized(rotationValues, capacity, 0);
		if (regionsRead)
			regionValues = resizedInts(regionValues, capacity * 4, 0);
		if (tintsRead)
			tintValues = resizedInts(tintValues, capacity, WHITE);
	}

	// A new array of a length: the values of another up to its length, then a value. Each value is pushed, so a page's array is packed.
	static function resized(values:Array<Float>, length:Int, fill:Float):Array<Float> {
		var copy:Array<Float> = [];
		var kept = values.length < length ? values.length : length;
		for (i in 0...kept)
			copy.push(values[i]);
		for (_ in kept...length)
			copy.push(fill);
		return copy;
	}

	static function resizedInts(values:Array<Int>, length:Int, fill:Int):Array<Int> {
		var copy:Array<Int> = [];
		var kept = values.length < length ? values.length : length;
		for (i in 0...kept)
			copy.push(values[i]);
		for (_ in kept...length)
			copy.push(fill);
		return copy;
	}

	// The image's texture and size retained for the draws that follow. Returns false while the image loads or without an image; after
	// the load failed, true with resolvedFailed set.
	function resolve(renderer:Renderer):Bool {
		if (imageHandle.toInt() == 0)
			return false;
		var image = imageHandle.resource;
		var failed = image == null;
		if (failed && !imageHandle.failed)
			return false;
		var texture = failed ? renderer.useQuads().white() : renderer.useImages().texture(imageHandle);
		var width = failed ? 0 : image.width,
			height = failed ? 0 : image.height;
		if (failed != resolvedFailed || texture != resolvedTexture || width != imageWidth || height != imageHeight)
			resolvedChanges++;
		resolvedFailed = failed;
		resolvedTexture = texture;
		imageWidth = width;
		imageHeight = height;
		resolvedVersion = GpuImages.version;
		return true;
	}

	// The quads drawn: written into the frame's quads after the nodes before the batch (by alpha, in their run), or drawn alone through
	// the blend's pipeline, or drawn from the static buffer.
	override function draw(renderer:Renderer, opacity:Float):Void {
		if (quadCount == 0 || ((resolvedVersion != GpuImages.version || resolvedFailed) && !resolve(renderer)))
			return;
		var quads = renderer.useQuads();
		var sampling = resolvedFailed ? Sampling.NEAREST : Sampling.LINEAR;
		if (isStatic) {
			drawStatic(renderer, quads, sampling, opacity);
			return;
		}
		if (staticBuffer != 0)
			disposeStatic();
		if (blendState != 0)
			quads.flush();
		// The quads written a flush's room at a time, by alpha after the nodes before them, or each part drawn through the blend's pipeline.
		var done = 0;
		while (done < quadCount) {
			var room = quads.room();
			if (room == 0) {
				quads.flush();
				continue;
			}
			var part = quadCount - done < room ? quadCount - done : room;
			writeRecords(quads, quads.reserve(resolvedTexture, sampling, part), done, part, laidLeft, laidTop, opacity);
			done += part;
			if (blendState != 0)
				flushBlended(quads);
		}
	}

	// The quad batch's pipeline for the blend.
	function pipeline(quads:QuadBatch):Int
		return quads.pipelineOf(0, blendState, blendState == 0 ? Blend.ALPHA : blendState == 1 ? Blend.ADDITIVE : Blend.OPAQUE);

	// The quads added since the last flush drawn through the blend's pipeline.
	function flushBlended(quads:QuadBatch):Void {
		var p = quads.useProgram();
		quads.writeView(p);
		quads.flushThrough(p, pipeline(quads));
	}

	// A static batch drawn from its buffer, its records written again first when they changed, placed at the node through the view.
	function drawStatic(renderer:Renderer, quads:QuadBatch, sampling:Sampling, opacity:Float):Void {
		quads.flush();
		if (countedRenderer != renderer) {
			countedRenderer = renderer;
			restoredCount++;
			renderer.restores.push(() -> restoredCount++);
		}
		if (staticBuffer != 0 && (staticRestores != restoredCount || staticGraphics != renderer.graphics))
			staticBuffer = 0;
		if (staticBuffer == 0 || !written || pivotX != writtenPivotX || pivotY != writtenPivotY || opacity != writtenOpacity
			|| resolvedChanges != writtenChanges) {
			if (staticBuffer != 0)
				disposeStatic();
			quads.ensureRecords(quadCount);
			writeRecords(quads, 0, 0, quadCount, 0, 0, opacity);
			staticBuffer = renderer.graphics.createStaticBuffer(quads.records, quadCount * QuadBatch.RECORD_BYTES, false);
			staticGraphics = renderer.graphics;
			staticRestores = restoredCount;
			written = true;
			writtenPivotX = pivotX;
			writtenPivotY = pivotY;
			writtenOpacity = opacity;
			writtenChanges = resolvedChanges;
		}
		var p = quads.useProgram();
		var offsetX = quads.viewOffsetX, offsetY = quads.viewOffsetY;
		quads.viewOffsetX = offsetX + laidLeft * quads.viewScaleX;
		quads.viewOffsetY = offsetY + laidTop * quads.viewScaleY;
		quads.writeView(p);
		quads.viewOffsetX = offsetX;
		quads.viewOffsetY = offsetY;
		quads.useCorners();
		quads.buffers[0] = quads.corners;
		quads.buffers[1] = staticBuffer;
		quads.offsets[1] = 0;
		quads.textures[0] = resolvedTexture;
		quads.samplings[0] = sampling;
		renderer.graphics.draw(pipeline(quads), quads.buffers, quads.offsets, quads.indices, 0, 6, 0, quadCount, quads.textures, quads.samplings, p.uniforms);
	}

	// The static buffer disposed, unless a lost context or another renderer's graphics already did.
	function disposeStatic():Void {
		if (staticBuffer != 0 && staticRestores == restoredCount && staticGraphics != null)
			staticGraphics.disposeBuffer(staticBuffer);
		staticBuffer = 0;
		staticGraphics = null;
	}

	// A number of the quads' records, from the quad at index from, written into the quad batch's records from a record's index, each
	// placed from an origin in design pixels, its alpha multiplied by opacity. The quads whose values weren't read are written at their
	// defaults, without reading the arrays.
	function writeRecords(quads:QuadBatch, first:Int, from:Int, count:Int, originX:Float, originY:Float, opacity:Float):Void {
		#if js
		var floats = quads.floats, words = quads.words;
		#elseif cpp
		var floats = quads.records.getData(), words = floats;
		#else
		var floats = quads.records, words = floats;
		#end
		var end = from + count, at = first * RECORD_WORDS, p = positions;
		var failed = resolvedFailed;
		// The whole image's size and region, and the color of a quad that isn't tinted.
		var fullWidth:Float = imageWidth, fullHeight:Float = imageHeight;
		var plain = failed ? MAGENTA : WHITE;
		var plainAlpha = Math.round(255 * opacity);
		var plainWord = (plainAlpha > 255 ? 255 : plainAlpha) << 24 | (plain & 0xff) << 16 | (plain & 0xff00) | ((plain >> 16) & 0xff);
		var pivotX = this.pivotX, pivotY = this.pivotY;
		if (!sizesRead && !rotationsRead && !regionsRead && !tintsRead) {
			// Every quad the whole image's size, unturned and white: its corners its position less the pivot's offsets.
			var left = originX - pivotX * fullWidth,
				top = originY - pivotY * fullHeight;
			var right = left + fullWidth, bottom = top + fullHeight;
			for (i in from...end) {
				var x = p[i * 2], y = p[i * 2 + 1];
				putFloat(floats, at, x + left);
				putFloat(floats, at + 1, y + top);
				putFloat(floats, at + 2, x + left);
				putFloat(floats, at + 3, y + bottom);
				putFloat(floats, at + 4, x + right);
				putFloat(floats, at + 5, y + bottom);
				putFloat(floats, at + 6, x + right);
				putFloat(floats, at + 7, y + top);
				putFloat(floats, at + 8, 0);
				putFloat(floats, at + 9, 0);
				putFloat(floats, at + 10, 1);
				putFloat(floats, at + 11, 1);
				putWord(words, at + 12, plainWord);
				at += RECORD_WORDS;
			}
			return;
		}
		var sizesOn = sizesRead,
			rotationsOn = rotationsRead,
			regionsOn = regionsRead,
			tintsOn = tintsRead;
		var sizes = sizeValues,
			rotations = rotationValues,
			regions = regionValues,
			tints = tintValues;
		var scaleU = fullWidth > 0 ? 1 / fullWidth : 0.,
			scaleV = fullHeight > 0 ? 1 / fullHeight : 0.;
		var faded = opacity < 1;
		for (i in from...end) {
			var x = originX + p[i * 2], y = originY + p[i * 2 + 1];
			var width = fullWidth, height = fullHeight;
			var u0 = 0., v0 = 0., u1 = 1., v1 = 1.;
			if (regionsOn) {
				var regionWidth = regions[i * 4 + 2],
					regionHeight = regions[i * 4 + 3];
				if (regionWidth != 0 && regionHeight != 0) {
					width = regionWidth;
					height = regionHeight;
					if (!failed) {
						var regionX = regions[i * 4],
							regionY = regions[i * 4 + 1];
						u0 = regionX * scaleU;
						v0 = regionY * scaleV;
						u1 = (regionX + regionWidth) * scaleU;
						v1 = (regionY + regionHeight) * scaleV;
					}
				}
			}
			if (sizesOn) {
				var w = sizes[i * 2], h = sizes[i * 2 + 1];
				if (w != 0)
					width = w;
				if (h != 0)
					height = h;
			}
			var left = -pivotX * width, top = -pivotY * height;
			var right = left + width, bottom = top + height;
			var turn = rotationsOn ? rotations[i] : 0.;
			if (turn == 0) {
				putFloat(floats, at, x + left);
				putFloat(floats, at + 1, y + top);
				putFloat(floats, at + 2, x + left);
				putFloat(floats, at + 3, y + bottom);
				putFloat(floats, at + 4, x + right);
				putFloat(floats, at + 5, y + bottom);
				putFloat(floats, at + 6, x + right);
				putFloat(floats, at + 7, y + top);
			} else {
				// Each corner turned about the pivot: clockwise on the screen, where y grows downward.
				var c = Math.cos(turn), s = Math.sin(turn);
				putFloat(floats, at, x + left * c - top * s);
				putFloat(floats, at + 1, y + left * s + top * c);
				putFloat(floats, at + 2, x + left * c - bottom * s);
				putFloat(floats, at + 3, y + left * s + bottom * c);
				putFloat(floats, at + 4, x + right * c - bottom * s);
				putFloat(floats, at + 5, y + right * s + bottom * c);
				putFloat(floats, at + 6, x + right * c - top * s);
				putFloat(floats, at + 7, y + right * s + top * c);
			}
			putFloat(floats, at + 8, u0);
			putFloat(floats, at + 9, v0);
			putFloat(floats, at + 10, u1);
			putFloat(floats, at + 11, v1);
			if (tintsOn && !failed) {
				var color = tints[i];
				var alpha = color >>> 24;
				if (faded) {
					alpha = Math.round(alpha * opacity);
					if (alpha > 255)
						alpha = 255;
				}
				putWord(words, at + 12, alpha << 24 | (color & 0xff) << 16 | (color & 0xff00) | ((color >> 16) & 0xff));
			} else
				putWord(words, at + 12, plainWord);
			at += RECORD_WORDS;
		}
	}

	// Writes a float at a word's index in the records: in a page through the records' float view, natively without Bytes.setFloat's
	// bounds check and call.
	#if js
	static inline function putFloat(floats:js.lib.Float32Array, index:Int, value:Float):Void
		floats[index] = value;

	static inline function putWord(words:js.lib.Uint32Array, index:Int, value:Int):Void
		words[index] = value;
	#elseif cpp
	static inline function putFloat(data:haxe.io.BytesData, index:Int, value:Float):Void
		untyped __global__.__hxcpp_memory_set_float(data, index << 2, value);

	static inline function putWord(data:haxe.io.BytesData, index:Int, value:Int):Void
		untyped __global__.__hxcpp_memory_set_i32(data, index << 2, value);
	#else
	static inline function putFloat(bytes:Bytes, index:Int, value:Float):Void
		bytes.setFloat(index << 2, value);

	static inline function putWord(bytes:Bytes, index:Int, value:Int):Void
		bytes.setInt32(index << 2, value);
	#end

	// The batch's use of its image ended, and its static buffer disposed, with the node.
	override function disposeTree():Void {
		super.disposeTree();
		disposeStatic();
		imageHandle = ResourceHandle.none;
	}
}
