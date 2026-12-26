package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.geometry.Aabb2d;
import helix.gyre.BatchFloats;
import helix.gyre.BatchInts;
import helix.gyre.BlendMode;
import helix.gyre.ResourceHandle;
import helix.math.Matrix3;
import helix.math.Trig;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.images.ImageData;

/** The quads of an image batch, which both batch nodes contain (`UiImageBatch` in the UI, `SpriteBatch2d` in a 2D layer): the arrays
	the application writes, their growth and write marks, the moves of a quad's values, and the draw. The draw writes the records into a
	copy on the GPU after a change, draws the copy at the draws between, and uploads records that change at consecutive draws into stream
	buffers, a part of 65536 quads at a time, through the batches' program (`batch.vert` and `quad.frag`).

	A node refuses a call on a disposed node, and the quads' calls refuse an index outside the quads. Before each draw, the node sets
	the place the quads are drawn at (`placeAt`): a matrix from the quads' units into design pixels, the UI node's top left or a 2D
	node's world through its layer's camera. The matrix is written into the program's uniforms, so a moved node doesn't write the
	records again. Linked by the first batch node. */
@:noCompletion
@:allow(helix.gyre)
class BatchQuads {
	// A quad's record, as batch.vert reads it: 8 words, its position, its size and its turn as floats, its region's left and top, then
	// its width and height, as two 16-bit numbers a word, and its color.
	static inline final RECORD_WORDS = 8;
	static inline final RECORD_BYTES = 32;
	// The quads written and uploaded at a time, each part into a buffer of its own: an upload of more than a few megabytes at once is far
	// slower a byte in a page (ANGLE over Vulkan), as is an upload into a buffer a draw of the frame reads, and the records written last
	// are still in the CPU's cache.
	static inline final PART_QUADS = 65536;
	static inline final WHITE = 0xffffffff;
	static inline final MAGENTA = 0xffff00ff;
	// The image's width and height after its load failed, in the quads' units, as UiImage.FAILED_SIZE and Sprite2d.FAILED_SIZE.
	static inline final FAILED_SIZE = 32;

	function new() {}

	// The quads drawn, set by the node's count.
	var count = 0;
	// The quads the arrays have room for.
	var capacity = 0;
	// The positions, and the arrays read by sizes, rotations, regions and tints, each empty until its first read, and whether it was
	// read. An array that wasn't read isn't read by the draw: its quads are drawn at its default. Each array is retained for the batch's
	// life, and its values are replaced when the capacity changes.
	final positions = new BatchFloats([], 2);
	final sizeValues = new BatchFloats([], 2);
	final rotationValues = new BatchFloats([], 1);
	final regionValues = new BatchInts([], 4);
	final tintValues = new BatchInts([], 1);
	var sizesRead = false;
	var rotationsRead = false;
	var regionsRead = false;
	var tintsRead = false;
	// The blend as the draw reads it: 0 by alpha, 1 added, 2 opaque, as QuadBatch's pipelines are keyed.
	var blendState = 0;

	// The place the quads are drawn at, set by placeAt: the matrix from the quads' units into design pixels (x' = a x + c y + x), and
	// whether a streamed part's records are written at the place's x and y (the UI's, its matrix the identity) instead of at the origin
	// with the place in the view.
	var placeA = 1.;
	var placeB = 0.;
	var placeC = 0.;
	var placeD = 1.;
	var placeX = 0.;
	var placeY = 0.;
	var streamsAtPlace = false;

	// The image's texture and size retained while the GPU copies' version is resolvedVersion: -1 until the first draw, and after the
	// image changes. resolvedFailed is whether the image's load failed: its quads are drawn magenta from the white texture, and the image
	// is resolved again each frame, as a hot reload may deliver it. resolvedChanges counts the resolves that changed any of them.
	var resolvedVersion = -1;
	var resolvedChanges = 0;
	var resolvedTexture = 0;
	var resolvedFailed = false;
	var imageWidth = 0;
	var imageHeight = 0;

	// The GPU's copy of the records: a static buffer a part, the first part's first, empty without a copy, the graphics they were
	// created on, their renderer's lost contexts' count (Renderer.staticBatchRestores) and the lost contexts counted then. copied is
	// whether the copy matches the arrays.
	final staticBuffers:Array<Int> = [];
	var staticGraphics:Null<IGraphics> = null;
	var staticCounter:Null<Array<Int>> = null;
	var staticRestores = 0;
	var copied = false;
	// Whether the count or the image changed since the last draw, and whether the records changed at the last draw: records that change
	// at consecutive draws are uploaded into the parts' stream buffers instead of a copy.
	var countChanged = false;
	var changedLastDraw = false;
	// The stream buffers the parts are appended to, the first part's first, and the graphics they were created on. A buffer is created at
	// its part's first use, replaced by a larger one while its part grows, and disposed with the batch.
	final partBuffers:Array<Int> = [];
	final partCapacities:Array<Int> = [];
	var partGraphics:Null<IGraphics> = null;
	// The opacity and the image's resolves (resolvedChanges) the records were last written with.
	var writtenOpacity = 0.;
	var writtenChanges = -1;

	// A new image: resolved again, and the records written again, at the next draw.
	function imageChanged():Void {
		resolvedVersion = -1;
		countChanged = true;
	}

	// The blend the quads are drawn in.
	function setBlend(value:BlendMode):Void
		blendState = value == Alpha ? 0 : value == Add ? 1 : 2;

	// The count set, 0 or more: the arrays grown when it passes their capacity, and the quads added set to their defaults in the arrays
	// that were read. Returns the count.
	function setCount(value:Int):Int {
		if (value < 0)
			value = 0;
		if (value > capacity)
			grow(value);
		var p = positions.values,
			sizes = sizeValues.values,
			rotations = rotationValues.values,
			regions = regionValues.values,
			tints = tintValues.values;
		for (i in count...value) {
			p[i * 2] = 0;
			p[i * 2 + 1] = 0;
			if (sizesRead) {
				sizes[i * 2] = 0;
				sizes[i * 2 + 1] = 0;
			}
			if (rotationsRead)
				rotations[i] = 0;
			if (regionsRead)
				for (k in 0...4)
					regions[i * 4 + k] = 0;
			if (tintsRead)
				tints[i] = WHITE;
		}
		if (value != count)
			countChanged = true;
		positions.inUse = sizeValues.inUse = value * 2;
		rotationValues.inUse = tintValues.inUse = value;
		regionValues.inUse = value * 4;
		return count = value;
	}

	function useSizes():BatchFloats {
		if (!sizesRead) {
			sizesRead = true;
			sizeValues.values = resized(sizeValues.values, capacity * 2, 0);
		}
		return sizeValues;
	}

	function useRotations():BatchFloats {
		if (!rotationsRead) {
			rotationsRead = true;
			rotationValues.values = resized(rotationValues.values, capacity, 0);
		}
		return rotationValues;
	}

	function useRegions():BatchInts {
		if (!regionsRead) {
			regionsRead = true;
			regionValues.values = resizedInts(regionValues.values, capacity * 4, 0);
		}
		return regionValues;
	}

	function useTints():BatchInts {
		if (!tintsRead) {
			tintsRead = true;
			tintValues.values = resizedInts(tintValues.values, capacity, WHITE);
		}
		return tintValues;
	}

	// Two quads' values exchanged in every array that was read, each marked written. Returns false for an index outside 0...count,
	// the arrays unchanged.
	function swapQuads(a:Int, b:Int):Bool {
		if (a < 0 || a >= count || b < 0 || b >= count)
			return false;
		swapValues(positions, a, b);
		if (sizesRead)
			swapValues(sizeValues, a, b);
		if (rotationsRead)
			swapValues(rotationValues, a, b);
		if (regionsRead)
			swapInts(regionValues, a, b);
		if (tintsRead)
			swapInts(tintValues, a, b);
		return true;
	}

	// One quad's values copied over another's in every array that was read, each marked written. Returns false for an index outside
	// 0...count, the arrays unchanged.
	function copyQuad(from:Int, to:Int):Bool {
		if (from < 0 || from >= count || to < 0 || to >= count)
			return false;
		copyValues(positions, from, to);
		if (sizesRead)
			copyValues(sizeValues, from, to);
		if (rotationsRead)
			copyValues(rotationValues, from, to);
		if (regionsRead)
			copyInts(regionValues, from, to);
		if (tintsRead)
			copyInts(tintValues, from, to);
		return true;
	}

	// A quad removed: the last quad's values copied over its values, and the count lowered by one. Returns false for an index outside
	// 0...count, the arrays unchanged.
	function removeQuad(index:Int):Bool {
		if (index < 0 || index >= count)
			return false;
		var last = count - 1;
		if (index != last)
			copyQuad(last, index);
		setCount(last);
		return true;
	}

	// The arrays shrunk to the count.
	function trim():Void {
		capacity = count;
		resize();
	}

	// Two quads' values exchanged in an array, the array marked written.
	static function swapValues(array:BatchFloats, a:Int, b:Int):Void {
		var values = array.values, n = array.perQuad;
		for (k in 0...n) {
			var kept = values[a * n + k];
			values[a * n + k] = values[b * n + k];
			values[b * n + k] = kept;
		}
		array.changed = true;
	}

	static function swapInts(array:BatchInts, a:Int, b:Int):Void {
		var values = array.values, n = array.perQuad;
		for (k in 0...n) {
			var kept = values[a * n + k];
			values[a * n + k] = values[b * n + k];
			values[b * n + k] = kept;
		}
		array.changed = true;
	}

	// One quad's values copied over another's in an array, the array marked written.
	static function copyValues(array:BatchFloats, from:Int, to:Int):Void {
		var values = array.values, n = array.perQuad;
		for (k in 0...n)
			values[to * n + k] = values[from * n + k];
		array.changed = true;
	}

	static function copyInts(array:BatchInts, from:Int, to:Int):Void {
		var values = array.values, n = array.perQuad;
		for (k in 0...n)
			values[to * n + k] = values[from * n + k];
		array.changed = true;
	}

	// The arrays grown to contain a number of quads, the capacity doubled until it does.
	function grow(quadCount:Int):Void {
		var grown = capacity < 8 ? 8 : capacity;
		while (grown < quadCount)
			grown *= 2;
		capacity = grown;
		resize();
	}

	// The arrays' values replaced by values of the capacity's length, the values up to it retained.
	function resize():Void {
		positions.values = resized(positions.values, capacity * 2, 0);
		if (sizesRead)
			sizeValues.values = resized(sizeValues.values, capacity * 2, 0);
		if (rotationsRead)
			rotationValues.values = resized(rotationValues.values, capacity, 0);
		if (regionsRead)
			regionValues.values = resizedInts(regionValues.values, capacity * 4, 0);
		if (tintsRead)
			tintValues.values = resizedInts(tintValues.values, capacity, WHITE);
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

	// The place the next draw draws the quads at: the matrix from the quads' units into design pixels, its linear part a, b, c and d and
	// its move x and y, and whether a streamed part's records are written at x and y (the matrix then the identity).
	function placeAt(a:Float, b:Float, c:Float, d:Float, x:Float, y:Float, streamsAtPlace:Bool):Void {
		placeA = a;
		placeB = b;
		placeC = c;
		placeD = d;
		placeX = x;
		placeY = y;
		this.streamsAtPlace = streamsAtPlace;
	}

	// The image's texture and size retained for the draws that follow. Returns false while the image loads or without an image; after
	// the load failed, true with resolvedFailed set.
	function resolve(renderer:Renderer, imageHandle:ResourceHandle<ImageData>):Bool {
		if (imageHandle.toInt() == 0)
			return false;
		var image = imageHandle.resource;
		var failed = image == null;
		if (failed && !imageHandle.failed)
			return false;
		var texture = failed ? renderer.useQuads().white() : renderer.useImages().texture(imageHandle);
		var width = failed ? FAILED_SIZE : image.width,
			height = failed ? FAILED_SIZE : image.height;
		if (failed != resolvedFailed || texture != resolvedTexture || width != imageWidth || height != imageHeight)
			resolvedChanges++;
		resolvedFailed = failed;
		resolvedTexture = texture;
		imageWidth = width;
		imageHeight = height;
		resolvedVersion = GpuImages.version;
		return true;
	}

	// The quads drawn through the batches' program at the place set last, after the quads added to the quad batch before them: from the
	// GPU's copy, written first when the records changed, or written and drawn a part at a time when the records changed at the last
	// draw too.
	function draw(renderer:Renderer, imageHandle:ResourceHandle<ImageData>, opacity:Float, anchorX:Float, anchorY:Float):Void {
		if (count == 0 || ((resolvedVersion != GpuImages.version || resolvedFailed) && !resolve(renderer, imageHandle)))
			return;
		var quads = renderer.useQuads();
		quads.flush();
		var sampling = resolvedFailed ? Sampling.NEAREST : Sampling.LINEAR;
		var changed = countChanged || positions.changed || sizeValues.changed || rotationValues.changed || regionValues.changed || tintValues.changed
			|| opacity != writtenOpacity || resolvedChanges != writtenChanges;
		countChanged = positions.changed = sizeValues.changed = rotationValues.changed = regionValues.changed = tintValues.changed = false;
		writtenOpacity = opacity;
		writtenChanges = resolvedChanges;
		var streamed = changed && changedLastDraw;
		changedLastDraw = changed;
		if (changed)
			copied = false;
		if (streamed) {
			if (staticBuffers.length > 0)
				disposeStatic();
			drawStreamed(renderer, quads, sampling, opacity, anchorX, anchorY);
		} else
			drawCopied(renderer, quads, sampling, opacity, anchorX, anchorY);
	}

	// The records written and drawn a part at a time, each part appended to a stream buffer of its own.
	function drawStreamed(renderer:Renderer, quads:QuadBatch, sampling:Sampling, opacity:Float, anchorX:Float, anchorY:Float):Void {
		var originX = streamsAtPlace ? placeX : 0.,
			originY = streamsAtPlace ? placeY : 0.;
		var p = quads.useBatchProgram();
		writePlace(quads, p, placeX - originX, placeY - originY);
		writeAnchor(p, anchorX, anchorY);
		var pipeline = pipeline(quads);
		quads.ensureBytes((count < PART_QUADS ? count : PART_QUADS) * RECORD_BYTES);
		var graphics = renderer.graphics;
		if (partGraphics != graphics) {
			// Another renderer's graphics: the buffers created on the last are left to it.
			partBuffers.resize(0);
			partCapacities.resize(0);
			partGraphics = graphics;
		}
		quads.useCorners();
		quads.buffers[0] = quads.corners;
		quads.offsets[1] = 0;
		var done = 0, index = 0;
		while (done < count) {
			var part = count - done < PART_QUADS ? count - done : PART_QUADS;
			var bytes = part * RECORD_BYTES;
			if (index == partBuffers.length) {
				partBuffers.push(graphics.createBuffer(bytes));
				partCapacities.push(bytes);
			} else if (partCapacities[index] < bytes) {
				// Retired until the frame that drew from it has ended.
				quads.retired.push(partBuffers[index]);
				var grown = partCapacities[index] * 2;
				partCapacities[index] = grown < bytes ? bytes : grown > PART_QUADS * RECORD_BYTES ? PART_QUADS * RECORD_BYTES : grown;
				partBuffers[index] = graphics.createBuffer(partCapacities[index]);
			}
			writeRecords(quads, done, part, originX, originY, opacity);
			graphics.appendBuffer(partBuffers[index], quads.records, bytes);
			quads.buffers[1] = partBuffers[index];
			quads.textures[0] = resolvedTexture;
			quads.samplings[0] = sampling;
			graphics.draw(pipeline, quads.buffers, quads.offsets, quads.indices, 0, 6, 0, part, quads.textures, quads.samplings, p.uniforms);
			Performance.countDraw(6, part);
			done += part;
			index++;
		}
	}

	// The place written into the batches' program: quadView, the quad batch's view moved by x and y design pixels, and batchAxes, the
	// place's linear part.
	function writePlace(quads:QuadBatch, p:Program, x:Float, y:Float):Void {
		var offsetX = quads.viewOffsetX, offsetY = quads.viewOffsetY;
		quads.viewOffsetX = offsetX + x * quads.viewScaleX;
		quads.viewOffsetY = offsetY + y * quads.viewScaleY;
		quads.writeView(p);
		quads.viewOffsetX = offsetX;
		quads.viewOffsetY = offsetY;
		var block = p.blockOf("batchAxes"), at = p.offsetOf("batchAxes");
		block.setFloat(at, placeA);
		block.setFloat(at + 4, placeB);
		block.setFloat(at + 8, placeC);
		block.setFloat(at + 12, placeD);
	}

	// The anchor and the region's scale written into the batches' program: batchAnchor's x and y the anchor, z and w 65535 over the
	// image's width and height (over 1 after the load failed, the white texture's).
	function writeAnchor(p:Program, anchorX:Float, anchorY:Float):Void {
		var block = p.blockOf("batchAnchor"), at = p.offsetOf("batchAnchor");
		block.setFloat(at, anchorX);
		block.setFloat(at + 4, anchorY);
		block.setFloat(at + 8, resolvedFailed ? 65535 : imageWidth > 0 ? 65535 / imageWidth : 0);
		block.setFloat(at + 12, resolvedFailed ? 65535 : imageHeight > 0 ? 65535 / imageHeight : 0);
	}

	// The batches' pipeline for the blend: the quad's corner numbers, then the records as instances, without depth. Created at its first
	// use, and by the platform again after a lost context under its handle.
	function pipeline(quads:QuadBatch):Int {
		var handle = quads.batchPipelines[blendState];
		if (handle != 0)
			return handle;
		var s = quads.useBatchProgram().shader;
		return quads.batchPipelines[blendState] = quads.graphics.createPipeline({
			shader: quads.useBatchProgram().handle,
			buffers: [
				{stride: 4, instanced: false, attributes: [{slot: s.getAttribute("quadCorner").slot, format: Float1, offset: 0}]},
				{
					stride: RECORD_BYTES,
					instanced: true,
					attributes: [
						{slot: s.getAttribute("batchPlace").slot, format: Float4, offset: 0},
						{slot: s.getAttribute("batchTurn").slot, format: Float1, offset: 16},
						{slot: s.getAttribute("batchRegion").slot, format: UShort4Norm, offset: 20},
						{slot: s.getAttribute("quadColor").slot, format: UByte4Norm, offset: 28}
					]
				}
			],
			primitive: Triangles,
			indexed: true,
			blend: blendState == 0 ? Blend.ALPHA : blendState == 1 ? Blend.ADDITIVE : Blend.OPAQUE,
			depthTest: Off,
			depthWrite: false,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ClipScale,
			flipBlockSlot: quads.useBatchProgram().placeOf("clipScale").blockSlot,
			flipOffset: quads.useBatchProgram().placeOf("clipScale").offset
		});
	}

	// The records drawn from the GPU's copy, a static buffer a part, written first when the copy doesn't match the arrays, drawn at the
	// place through the view.
	function drawCopied(renderer:Renderer, quads:QuadBatch, sampling:Sampling, opacity:Float, anchorX:Float, anchorY:Float):Void {
		var counter = renderer.staticBatchRestores;
		if (counter == null) {
			var counted = [0];
			counter = renderer.staticBatchRestores = counted;
			renderer.restores.push(() -> counted[0]++);
		}
		// Buffers of another renderer's are disposed on its graphics, ones from before a lost context forgotten.
		if (staticBuffers.length > 0 && staticCounter != counter)
			disposeStatic();
		if (staticBuffers.length > 0 && staticRestores != counter[0]) {
			staticBuffers.resize(0);
			copied = false;
		}
		var graphics = renderer.graphics;
		if (!copied) {
			if (staticBuffers.length > 0)
				disposeStatic();
			quads.ensureBytes((count < PART_QUADS ? count : PART_QUADS) * RECORD_BYTES);
			var done = 0;
			while (done < count) {
				var part = count - done < PART_QUADS ? count - done : PART_QUADS;
				writeRecords(quads, done, part, 0, 0, opacity);
				staticBuffers.push(graphics.createStaticBuffer(quads.records, part * RECORD_BYTES, false));
				done += part;
			}
			staticGraphics = graphics;
			staticCounter = counter;
			staticRestores = counter[0];
			copied = true;
		}
		var p = quads.useBatchProgram();
		writePlace(quads, p, placeX, placeY);
		writeAnchor(p, anchorX, anchorY);
		var pipeline = pipeline(quads);
		quads.useCorners();
		quads.buffers[0] = quads.corners;
		quads.offsets[1] = 0;
		var done = 0, index = 0;
		while (done < count) {
			var part = count - done < PART_QUADS ? count - done : PART_QUADS;
			quads.buffers[1] = staticBuffers[index];
			quads.textures[0] = resolvedTexture;
			quads.samplings[0] = sampling;
			graphics.draw(pipeline, quads.buffers, quads.offsets, quads.indices, 0, 6, 0, part, quads.textures, quads.samplings, p.uniforms);
			Performance.countDraw(6, part);
			done += part;
			index++;
		}
	}

	// The static buffers disposed on the graphics they were created on, unless a lost context since already did, and the copy forgotten.
	function disposeStatic():Void {
		if (staticGraphics != null && staticCounter != null && staticRestores == staticCounter[0])
			for (b in staticBuffers)
				staticGraphics.disposeBuffer(b);
		staticBuffers.resize(0);
		staticGraphics = null;
		staticCounter = null;
		copied = false;
	}

	// A number of the quads' records, from the quad at index from, written into the quad batch's records from its start, each placed
	// from an origin in the quads' units, its alpha multiplied by opacity. The quads whose values weren't read are written at their
	// defaults, without reading the arrays.
	function writeRecords(quads:QuadBatch, from:Int, count:Int, originX:Float, originY:Float, opacity:Float):Void {
		#if js
		var floats = quads.floats, words = quads.words;
		#elseif cpp
		var floats = quads.records.getData(), words = floats;
		#else
		var floats = quads.records, words = floats;
		#end
		var end = from + count, at = 0, p = positions.values;
		var failed = resolvedFailed;
		// The whole image's size and region (the white texel's after the load failed), and the color of a quad that isn't tinted.
		var fullWidth:Float = imageWidth, fullHeight:Float = imageHeight;
		var wholeRegion = failed ? 1 | 1 << 16 : (imageWidth & 0xffff) | (imageHeight & 0xffff) << 16;
		var plain = failed ? MAGENTA : WHITE;
		var plainAlpha = Math.round(255 * opacity);
		var plainWord = (plainAlpha > 255 ? 255 : plainAlpha) << 24 | (plain & 0xff) << 16 | (plain & 0xff00) | ((plain >> 16) & 0xff);
		if (!sizesRead && !rotationsRead && !regionsRead && !tintsRead) {
			for (i in from...end) {
				putFloat(floats, at, originX + p[i * 2]);
				putFloat(floats, at + 1, originY + p[i * 2 + 1]);
				putFloat(floats, at + 2, fullWidth);
				putFloat(floats, at + 3, fullHeight);
				putFloat(floats, at + 4, 0);
				putWord(words, at + 5, 0);
				putWord(words, at + 6, wholeRegion);
				putWord(words, at + 7, plainWord);
				at += RECORD_WORDS;
			}
			return;
		}
		var faded = opacity < 1;
		var sizesOn = sizesRead,
			rotationsOn = rotationsRead,
			regionsOn = regionsRead,
			tintsOn = tintsRead;
		var sizes = sizeValues.values,
			rotations = rotationValues.values,
			regions = regionValues.values,
			tints = tintValues.values;
		for (i in from...end) {
			var width = fullWidth, height = fullHeight;
			var corner = 0, extent = wholeRegion;
			if (regionsOn) {
				var regionWidth = clampRegion(regions[i * 4 + 2]),
					regionHeight = clampRegion(regions[i * 4 + 3]);
				if (regionWidth != 0 && regionHeight != 0) {
					width = regionWidth;
					height = regionHeight;
					if (!failed) {
						corner = clampRegion(regions[i * 4]) | clampRegion(regions[i * 4 + 1]) << 16;
						extent = regionWidth | regionHeight << 16;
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
			putFloat(floats, at, originX + p[i * 2]);
			putFloat(floats, at + 1, originY + p[i * 2 + 1]);
			putFloat(floats, at + 2, width);
			putFloat(floats, at + 3, height);
			putFloat(floats, at + 4, rotationsOn ? rotations[i] : 0.);
			putWord(words, at + 5, corner);
			putWord(words, at + 6, extent);
			if (tintsOn && !failed) {
				var color = tints[i];
				var alpha = color >>> 24;
				if (faded) {
					alpha = Math.round(alpha * opacity);
					if (alpha > 255)
						alpha = 255;
				}
				putWord(words, at + 7, alpha << 24 | (color & 0xff) << 16 | (color & 0xff00) | ((color >> 16) & 0xff));
			} else
				putWord(words, at + 7, plainWord);
			at += RECORD_WORDS;
		}
	}

	// A region's value clamped to a record's 16 bits, 0 to 65535.
	static inline function clampRegion(value:Int):Int
		return value < 0 ? 0 : value > 0xffff ? 0xffff : value;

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

	// Grows a box by every quad's four corners through a matrix, each quad placed and turned about the anchor as batch.vert places it,
	// its size read as writeRecords reads it, from the image as set now. Returns whether a quad of a size was added: false without
	// quads, or while the image loads and a quad's size is the image's.
	function addBounds(imageHandle:ResourceHandle<ImageData>, anchorX:Float, anchorY:Float, world:Matrix3, box:Aabb2d):Bool {
		var image = imageHandle.toInt() != 0 ? imageHandle.resource : null;
		var failed = imageHandle.toInt() != 0 && image == null && imageHandle.failed;
		var fullWidth:Float = image != null ? image.width : failed ? FAILED_SIZE : 0;
		var fullHeight:Float = image != null ? image.height : failed ? FAILED_SIZE : 0;
		var p = positions.values,
			sizes = sizeValues.values,
			rotations = rotationValues.values,
			regions = regionValues.values;
		var a = world.a, b = world.b, c = world.c, d = world.d, tx = world.tx, ty = world.ty;
		var added = false;
		for (i in 0...count) {
			var width = fullWidth, height = fullHeight;
			if (regionsRead) {
				var regionWidth = clampRegion(regions[i * 4 + 2]),
					regionHeight = clampRegion(regions[i * 4 + 3]);
				if (regionWidth != 0 && regionHeight != 0) {
					width = regionWidth;
					height = regionHeight;
				}
			}
			if (sizesRead) {
				if (sizes[i * 2] != 0)
					width = sizes[i * 2];
				if (sizes[i * 2 + 1] != 0)
					height = sizes[i * 2 + 1];
			}
			if (width == 0 || height == 0)
				continue;
			var turn = rotationsRead ? rotations[i] : 0.;
			var cos = Trig.cos(turn), sin = Trig.sin(turn);
			var x = p[i * 2], y = p[i * 2 + 1];
			for (k in 0...4) {
				var ox = ((k < 2 ? 0 : 1) - anchorX) * width,
					oy = ((k == 0 || k == 3 ? 0 : 1) - anchorY) * height;
				var cornerX = x + ox * cos - oy * sin,
					cornerY = y + ox * sin + oy * cos;
				box.expand(a * cornerX + c * cornerY + tx, b * cornerX + d * cornerY + ty);
			}
			added = true;
		}
		return added;
	}

	// Whether a place in local units is within any quad, each sized and turned as addBounds reads it: the place converted into the quad's
	// own axes, then compared with the quad's extent from its anchor. A quad of a negative size extends the other way. While the image
	// loads, the quads aren't drawn. Linked by SceneLayer2d.pick alone.
	function contains(imageHandle:ResourceHandle<ImageData>, anchorX:Float, anchorY:Float, x:Float, y:Float):Bool {
		var image = imageHandle.resource;
		var failed = image == null && imageHandle.failed;
		if (image == null && !failed)
			return false;
		var fullWidth:Float = image != null ? image.width : FAILED_SIZE;
		var fullHeight:Float = image != null ? image.height : FAILED_SIZE;
		var p = positions.values,
			sizes = sizeValues.values,
			rotations = rotationValues.values,
			regions = regionValues.values;
		for (i in 0...count) {
			var width = fullWidth, height = fullHeight;
			if (regionsRead) {
				var regionWidth = clampRegion(regions[i * 4 + 2]),
					regionHeight = clampRegion(regions[i * 4 + 3]);
				if (regionWidth != 0 && regionHeight != 0) {
					width = regionWidth;
					height = regionHeight;
				}
			}
			if (sizesRead) {
				if (sizes[i * 2] != 0)
					width = sizes[i * 2];
				if (sizes[i * 2 + 1] != 0)
					height = sizes[i * 2 + 1];
			}
			if (width == 0 || height == 0)
				continue;
			var dx = x - p[i * 2], dy = y - p[i * 2 + 1];
			var across = dx, down = dy;
			if (rotationsRead) {
				var turn = rotations[i];
				var cos = Trig.cos(turn), sin = Trig.sin(turn);
				across = dx * cos + dy * sin;
				down = dy * cos - dx * sin;
			}
			var u = across / width + anchorX, v = down / height + anchorY;
			if (u >= 0 && u < 1 && v >= 0 && v < 1)
				return true;
		}
		return false;
	}

	// The batch's static buffers and its parts' buffers disposed, with its node.
	function dispose():Void {
		disposeStatic();
		if (partGraphics != null)
			for (b in partBuffers)
				partGraphics.disposeBuffer(b);
		partBuffers.resize(0);
		partCapacities.resize(0);
		partGraphics = null;
	}
}
