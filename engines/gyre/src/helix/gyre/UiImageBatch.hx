package helix.gyre;

import haxe.io.Bytes;
import helix.gyre.renderer.GpuImages;
import helix.gyre.renderer.Program;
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

	An application sets `quadCount`, then reads and writes each quad's values by index in the batch's arrays: `positions`, and `sizes`,
	`rotations`, `regions` and `tints` when the quads differ in them. The batch notices the writes. `swapQuads`, `copyQuad` and
	`removeQuad` move a quad's values in every array at once.

	The quads are written to the GPU at a draw after an array was written, or after `quadCount`, `imageHandle` or the opacity the batch
	is drawn at changed. Between those, the quads are drawn from a copy on the GPU, and moving the node or its parents doesn't write
	them again. Quads written at consecutive draws are uploaded at each, and are copied once more at the first draw after the writes
	stop.

	The batch uses its image's resource while the image is assigned, and the use ends when the batch is disposed. While its image loads,
	the batch isn't drawn. After the image's load failed, every quad is drawn solid magenta, and the image's size is 32 by 32 design
	pixels, which a quad without a size or a region is drawn at, as a `UiImage` without a size is.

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
		doesn't allocate once the arrays are large enough. An array read before the count grows remains the batch's array. */
	public var quadCount(default, set):Int = 0;

	/** Gets the quads' positions in design pixels from the node's top left, two values a quad: x, then y. Each quad's anchor is
		placed at its position. Quad `i`'s x is at index `i * 2`. Written in place. 0, 0 by default. */
	public var positions(default, null):BatchFloats = new BatchFloats([], 2);

	/** Gets the quads' sizes in design pixels, two values a quad: the width, then the height. Written in place. 0 by default.

		A width or height of 0 is the region's width or height. A negative width or height mirrors the quad about its anchor. Before
		the first read of `sizes`, every quad is the size of its region. */
	public var sizes(get, never):BatchFloats;

	/** Gets the quads' turns about their anchors in radians, one value a quad, clockwise on the screen. Written in place. 0 by default.

		Before the first read of `rotations`, every quad is unturned. */
	public var rotations(get, never):BatchFloats;

	/** Gets the regions of the image the quads draw, in the image's pixels, four values a quad: the left, the top, the width and the
		height. Written in place. 0 by default.

		Each value is clamped to 0 to 65535. A region of 0 width or 0 height is the whole image. Before the first read of `regions`,
		every quad draws the whole image. */
	public var regions(get, never):BatchInts;

	/** Gets the tints, the colors the quads' images are multiplied by, `0xAARRGGBB`, one value a quad. Written in place. White by default.

		Before the first read of `tints`, every quad is white. */
	public var tints(get, never):BatchInts;

	/** Gets or sets the anchor of every quad, the point placed at the quad's position, as a fraction of the quad's width from its left.
		0.5 by default, the middle. The quad turns about the anchor. */
	public var anchorX:Float = .5;

	/** Gets or sets the anchor of every quad, the point placed at the quad's position, as a fraction of the quad's height from its top.
		0.5 by default, the middle. The quad turns about the anchor. */
	public var anchorY:Float = .5;

	/** Gets or sets how every quad is combined with what's drawn behind it. `Alpha` by default.

		The batch's quads are drawn in draws of their own, after the UI nodes before the batch, in any blend. */
	public var blend(default, set):BlendMode = Alpha;

	/** Exchanges two quads' values in every array, and marks the arrays written.

		@param firstIndex  The index of one quad, 0 to `quadCount` less one.
		@param secondIndex  The index of the other quad, 0 to `quadCount` less one.
		@return  False when an index is outside the quads, or the batch is disposed. In that case the batch is unchanged. */
	public function swapQuads(firstIndex:Int, secondIndex:Int):Bool {
		var a = firstIndex, b = secondIndex;
		if (refused("swapQuads") || a < 0 || a >= quadCount || b < 0 || b >= quadCount)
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

	/** Copies one quad's values over another quad's in every array, and marks the arrays written.

		@param fromIndex  The index of the quad copied, 0 to `quadCount` less one.
		@param toIndex  The index of the quad written, 0 to `quadCount` less one.
		@return  False when an index is outside the quads, or the batch is disposed. In that case the batch is unchanged. */
	public function copyQuad(fromIndex:Int, toIndex:Int):Bool {
		var from = fromIndex, to = toIndex;
		if (refused("copyQuad") || from < 0 || from >= quadCount || to < 0 || to >= quadCount)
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

	/** Removes a quad: the last quad's values replace the quad's values in every array, and `quadCount` is lowered by one.

		_Note that the last quad moves to the removed quad's index, so the order of the quads changes._

		@param quadIndex  The index of the quad removed, 0 to `quadCount` less one.
		@return  False when the index is outside the quads, or the batch is disposed. In that case the batch is unchanged. */
	public function removeQuad(quadIndex:Int):Bool {
		if (refused("removeQuad") || quadIndex < 0 || quadIndex >= quadCount)
			return false;
		var last = quadCount - 1;
		if (quadIndex != last)
			copyQuad(last, quadIndex);
		quadCount = last;
		return true;
	}

	/** Shrinks the arrays to `quadCount` quads, releasing the memory a larger count used. An array read before remains the batch's
		array, its values retained. */
	public function trim():Void {
		if (refused("trim"))
			return;
		capacity = quadCount;
		resize();
	}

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
	// The image's width and height after its load failed, in design pixels, as UiImage.FAILED_SIZE.
	static inline final FAILED_SIZE = 32;

	// The quads the arrays have room for.
	var capacity = 0;
	// The arrays read by sizes, rotations, regions and tints, each empty until its first read, and whether it was read. An array that
	// wasn't read isn't read by the draw: its quads are drawn at its default. Each array is retained for the batch's life, and its values
	// are replaced when the capacity changes.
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

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		resolvedVersion = -1;
		countChanged = true;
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
		var p = positions.values,
			sizes = sizeValues.values,
			rotations = rotationValues.values,
			regions = regionValues.values,
			tints = tintValues.values;
		for (i in quadCount...value) {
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
		if (value != quadCount)
			countChanged = true;
		positions.inUse = sizeValues.inUse = value * 2;
		rotationValues.inUse = tintValues.inUse = value;
		regionValues.inUse = value * 4;
		return quadCount = value;
	}

	function set_blend(value:BlendMode):BlendMode {
		blendState = value == Alpha ? 0 : value == Add ? 1 : 2;
		return blend = value;
	}

	function get_sizes():BatchFloats {
		if (!sizesRead) {
			sizesRead = true;
			sizeValues.values = resized(sizeValues.values, capacity * 2, 0);
		}
		return sizeValues;
	}

	function get_rotations():BatchFloats {
		if (!rotationsRead) {
			rotationsRead = true;
			rotationValues.values = resized(rotationValues.values, capacity, 0);
		}
		return rotationValues;
	}

	function get_regions():BatchInts {
		if (!regionsRead) {
			regionsRead = true;
			regionValues.values = resizedInts(regionValues.values, capacity * 4, 0);
		}
		return regionValues;
	}

	function get_tints():BatchInts {
		if (!tintsRead) {
			tintsRead = true;
			tintValues.values = resizedInts(tintValues.values, capacity, WHITE);
		}
		return tintValues;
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

	// The quads drawn through the batches' program, after the UI's quads before the batch: from the GPU's copy, written first when the
	// records changed, or written and drawn a part at a time when the records changed at the last draw too.
	override function draw(renderer:Renderer, opacity:Float):Void {
		if (quadCount == 0 || ((resolvedVersion != GpuImages.version || resolvedFailed) && !resolve(renderer)))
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
			drawStreamed(renderer, quads, sampling, opacity);
		} else
			drawCopied(renderer, quads, sampling, opacity);
	}

	// The records written and drawn a part at a time, each part appended to a stream buffer of its own.
	function drawStreamed(renderer:Renderer, quads:QuadBatch, sampling:Sampling, opacity:Float):Void {
		var p = quads.useBatchProgram();
		quads.writeView(p);
		writeAnchor(p);
		var pipeline = pipeline(quads);
		quads.ensureBytes((quadCount < PART_QUADS ? quadCount : PART_QUADS) * RECORD_BYTES);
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
		while (done < quadCount) {
			var part = quadCount - done < PART_QUADS ? quadCount - done : PART_QUADS;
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
			writeRecords(quads, done, part, laidLeft, laidTop, opacity);
			graphics.appendBuffer(partBuffers[index], quads.records, bytes);
			quads.buffers[1] = partBuffers[index];
			quads.textures[0] = resolvedTexture;
			quads.samplings[0] = sampling;
			graphics.draw(pipeline, quads.buffers, quads.offsets, quads.indices, 0, 6, 0, part, quads.textures, quads.samplings, p.uniforms);
			done += part;
			index++;
		}
	}

	// The anchor and the region's scale written into the batches' program: batchAnchor's x and y the anchor, z and w 65535 over the
	// image's width and height (over 1 after the load failed, the white texture's).
	function writeAnchor(p:Program):Void {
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
			flip: None
		});
	}

	// The records drawn from the GPU's copy, a static buffer a part, written first when the copy doesn't match the arrays, placed at the
	// node through the view.
	function drawCopied(renderer:Renderer, quads:QuadBatch, sampling:Sampling, opacity:Float):Void {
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
			quads.ensureBytes((quadCount < PART_QUADS ? quadCount : PART_QUADS) * RECORD_BYTES);
			var done = 0;
			while (done < quadCount) {
				var part = quadCount - done < PART_QUADS ? quadCount - done : PART_QUADS;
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
		var offsetX = quads.viewOffsetX, offsetY = quads.viewOffsetY;
		quads.viewOffsetX = offsetX + laidLeft * quads.viewScaleX;
		quads.viewOffsetY = offsetY + laidTop * quads.viewScaleY;
		quads.writeView(p);
		quads.viewOffsetX = offsetX;
		quads.viewOffsetY = offsetY;
		writeAnchor(p);
		var pipeline = pipeline(quads);
		quads.useCorners();
		quads.buffers[0] = quads.corners;
		quads.offsets[1] = 0;
		var done = 0, index = 0;
		while (done < quadCount) {
			var part = quadCount - done < PART_QUADS ? quadCount - done : PART_QUADS;
			quads.buffers[1] = staticBuffers[index];
			quads.textures[0] = resolvedTexture;
			quads.samplings[0] = sampling;
			graphics.draw(pipeline, quads.buffers, quads.offsets, quads.indices, 0, 6, 0, part, quads.textures, quads.samplings, p.uniforms);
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
	// from an origin in design pixels, its alpha multiplied by opacity. The quads whose values weren't read are written at their defaults,
	// without reading the arrays.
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

	// The batch's use of its image ended, and its static buffers and its parts' buffers disposed, with the node.
	override function disposeTree():Void {
		super.disposeTree();
		disposeStatic();
		if (partGraphics != null)
			for (b in partBuffers)
				partGraphics.disposeBuffer(b);
		partBuffers.resize(0);
		partCapacities.resize(0);
		partGraphics = null;
		imageHandle = ResourceHandle.none;
	}
}
