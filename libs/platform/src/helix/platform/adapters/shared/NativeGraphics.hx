package helix.platform.adapters.shared;

import helix.platform.ColorChannels;
import helix.platform.IGraphics;
import helix.platform.PipelineDesc;
import helix.platform.Sampling;
import helix.platform.TextureFormat;
import haxe.io.Bytes;

/** Provides `IGraphics` for the native graphics adapters, passing each call as plain data to the C that each implements (graphics.h,
	through `GraphicsDeviceBridge`).

	A subclass sets up its C, builds programs from the dialect its C accepts (`createShader`) and shuts down. A call the C refuses throws. */
@:noCompletion
abstract class NativeGraphics implements IGraphics {
	/** Returns a program's layout as the C reads it, a line each: its attributes (`a <slot> <name>`), its uniform blocks
		(`u <slot> <v|f|b> <size> <name>`, b for a block both stages read), each followed by its members (`m <type> <offset> <count>
		<stride> <path>`), its textures (`t|s|c|d <slot> <v|f> <name>`), and where the fragment rows' uniform is, for a program with one
		(`y <index> <offset>`, as `FragCoordUniform` locates it). */
	static function layout(source:helix.platform.ShaderSource):String {
		// A matrix's later columns don't have a name: the C reads them by slot.
		var lines = [
			for (i in 0...source.attributes.length)
				if (source.attributes[i] != "") 'a $i ${source.attributes[i]}'
		];
		for (b in source.uniformBlocks) {
			lines.push('u ${b.slot} ${b.stage.charAt(0)} ${b.size} ${b.glslName}');
			for (m in b.members)
				lines.push('m ${m.type} ${m.offset} ${m.elementCount} ${m.stride} ${m.glslName}');
		}
		for (t in source.textures)
			lines.push('${t.shadow ? "s" : t.cube ? "c" : t.array ? "l" : t.data ? "d" : "t"} ${t.slot} ${t.stage.charAt(0)} ${t.glslName}');
		var rows = FragCoordUniform.index(source);
		if (rows >= 0)
			lines.push('y $rows ${FragCoordUniform.offset(source)}');
		return lines.join("\n");
	}

	static function pointer(data:Bytes):cpp.RawPointer<cpp.UInt8>
		return cpp.Pointer.arrayElem(data.getData(), 0).raw;

	// A handle of a kind for the C's number, which is 0 when the C refused.
	static function valid(kind:Int, number:Int):Int {
		if (number == 0)
			throw "Native resource creation failed";
		return GraphicsHandle.make(kind, number);
	}

	// The C's number in a texture handle, 0 when there isn't one: any other kind throws the message.
	static inline function textureOrNone(handle:Int, message:String):Int
		return handle == 0 ? 0 : GraphicsHandle.numberOf(handle, GraphicsHandle.TEXTURE, message);

	public function createTexture(width:Int, height:Int, levels:Array<Bytes>, format:TextureFormat = Rgba8):Int {
		if (levels.length == 0 || !canSample(format))
			throw "Invalid texture";
		var packed = packLevels(levels);
		return valid(GraphicsHandle.TEXTURE, GraphicsDeviceBridge.texture(width, height, pointer(packed), packed.length, levels.length, format));
	}

	public function createTextureFromImage(image:helix.platform.IDecodedImage, mipmapped:Bool = false):Int {
		var pixels = image.pixels();
		return mipmapped ? valid(GraphicsHandle.TEXTURE,
			GraphicsDeviceBridge.mipmappedTexture(image.width, image.height, pointer(pixels),
				pixels.length)) : createTexture(image.width, image.height, [pixels]);
	}

	public function createCubeTexture(size:Int, levels:Array<Bytes>, format:TextureFormat):Int {
		if (levels.length == 0 || !canSample(format))
			throw "Invalid cube texture";
		var packed = packLevels(levels);
		return valid(GraphicsHandle.TEXTURE, GraphicsDeviceBridge.cubeTexture(size, pointer(packed), packed.length, levels.length, format));
	}

	// Levels one after another in one buffer: the bridge points each mip level into it.
	static function packLevels(levels:Array<Bytes>):Bytes {
		var total = 0;
		for (level in levels)
			total += level.length;
		var packed = Bytes.alloc(total), at = 0;
		for (level in levels) {
			packed.blit(at, level, 0, level.length);
			at += level.length;
		}
		return packed;
	}

	public function createDataTexture(width:Int, height:Int):Int
		return valid(GraphicsHandle.TEXTURE, GraphicsDeviceBridge.dataTexture(width, height));

	public function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:Bytes):Void {
		var texture = GraphicsHandle.numberOf(handle, GraphicsHandle.TEXTURE, "Invalid native texture update");
		if (data.length == 0 || GraphicsDeviceBridge.updateTexture(texture, x, y, width, height, pointer(data), data.length) != 1)
			throw "Invalid native texture update";
	}

	public function canSample(format:TextureFormat):Bool
		return GraphicsDeviceBridge.canSample(format) == 1;

	public var msaaSampleCount(get, never):Int;

	function get_msaaSampleCount():Int
		return GraphicsDeviceBridge.msaaSamples();

	public var maxMsaaSampleCount(get, never):Int;

	function get_maxMsaaSampleCount():Int
		return GraphicsDeviceBridge.maxMsaaSamples();

	public var device(get, never):helix.platform.GraphicsDevice;

	function get_device():helix.platform.GraphicsDevice
		return {
			api: GraphicsDeviceBridge.deviceInfo(0).toString(),
			vendor: GraphicsDeviceBridge.deviceInfo(1).toString(),
			renderer: GraphicsDeviceBridge.deviceInfo(2).toString(),
			version: GraphicsDeviceBridge.deviceInfo(3).toString(),
			shadingLanguage: GraphicsDeviceBridge.deviceInfo(4).toString()
		};

	public var textureBytes(get, never):Float;

	function get_textureBytes():Float
		return GraphicsDeviceBridge.gpuBytes(1);

	public var bufferBytes(get, never):Float;

	function get_bufferBytes():Float
		return GraphicsDeviceBridge.gpuBytes(0);

	public function createBuffer(capacityBytes:Int):Int
		return valid(GraphicsHandle.BUFFER, GraphicsDeviceBridge.buffer(capacityBytes));

	public function createStaticBuffer(data:Bytes, bytes:Int, index:Bool):Int {
		if (bytes <= 0 || bytes > data.length)
			throw "Invalid static buffer";
		return valid(GraphicsHandle.BUFFER, GraphicsDeviceBridge.staticBuffer(pointer(data), bytes, index ? 1 : 0));
	}

	// A draw's arguments as the bridge reads them, retained from draw to draw and grown as required, so a draw doesn't allocate
	// anything: the texture handles and their samplings, the buffer handles and their offsets, and the uniform blocks' bytes one after
	// another by their index in uniforms (stage and slot: the vertex stage's 0 to 3, the fragment stage's 4 to 7), a block both read at
	// both. The bridge reads them during the call and doesn't retain any of them.
	var textureHandles = new haxe.ds.Vector<cpp.UInt32>(16);
	var textureModes = new haxe.ds.Vector<Int>(16);
	var bufferHandles = new haxe.ds.Vector<cpp.UInt32>(8);
	var bufferOffsetsPacked = new haxe.ds.Vector<Int>(8);
	var packed = Bytes.alloc(1024);

	// Packs the uniform blocks into `packed`, grown when they outgrow it, and returns their total bytes.
	function pack(uniforms:Array<Null<Bytes>>):Int {
		var total = 0;
		for (block in uniforms)
			if (block != null)
				total += block.length;
		if (packed.length < total) {
			var size = packed.length;
			while (size < total)
				size *= 2;
			packed = Bytes.alloc(size);
		}
		var at = 0;
		for (block in uniforms)
			if (block != null) {
				packed.blit(at, block, 0, block.length);
				at += block.length;
			}
		return total;
	}

	// The programs, by handle, as their sources describe them: whether Points pipelines may draw one, and its attributes' types, which
	// a pipeline's layout must feed. Set by program, from a subclass's createShader.
	final programs = new Map<Int, helix.platform.ShaderSource>();
	// The indexed pipelines, by handle: their program's handle. A draw reads it only to refuse an index buffer of another kind.
	final indexedPipelines = new Map<Int, Int>();

	/** Returns the handle of the program the C built, retaining its source, for a subclass's `createShader`.

		@param number  The C's number for the program, 0 when it didn't build.
		@param source  The program's source.
		@return  The program's handle.
		@throws String  A program the C didn't build. */
	function program(number:Int, source:helix.platform.ShaderSource):Int {
		if (number == 0)
			throw "The shader didn't build (see the log)";
		var handle = GraphicsHandle.make(GraphicsHandle.SHADER, number);
		programs.set(handle, source);
		return handle;
	}

	public function createPipeline(desc:PipelineDesc):Int {
		var shader = GraphicsHandle.numberOf(desc.shader, GraphicsHandle.SHADER, "Invalid pipeline shader");
		var program = programs.get(desc.shader);
		if (program == null)
			throw "Invalid pipeline shader";
		if (desc.primitive == helix.platform.Primitive.Points && program.points != true)
			throw "Invalid pipeline: Points over a program compiled without ShaderCompileOptions.points";
		PipelineLayout.check(desc, program.attributeTypes);
		// The description as the bridge reads it: the state, then each buffer's stride, step and attributes.
		var colorWrite:Int = desc.colorWrite == null ? (All : ColorChannels) : desc.colorWrite;
		var ints:Array<Int> = [
			shader,
			desc.primitive,
			desc.indexed ? 1 : 0,
			desc.blend,
			desc.depthTest,
			desc.depthWrite ? 1 : 0,
			desc.cull,
			desc.clockwise ? 1 : 0,
			desc.depthOnly ? 1 : 0,
			desc.flip,
			colorWrite,
			desc.flipBlockSlot == null ? 0 : desc.flipBlockSlot,
			desc.flipOffset == null ? 0 : desc.flipOffset,
			desc.buffers.length
		];
		for (b in desc.buffers) {
			ints.push(b.stride);
			ints.push(b.instanced ? 1 : 0);
			ints.push(b.attributes.length);
			for (a in b.attributes) {
				ints.push(a.slot);
				ints.push(a.format);
				ints.push(a.offset);
			}
		}
		// The constants for slots not fed by any buffer: each slot, then its four floats' bits, the missing ones 0, 0, 1 as
		// (0, 0, 0, 1) has them.
		var constants = desc.attributeConstants == null ? [] : desc.attributeConstants;
		ints.push(constants.length);
		for (c in constants) {
			ints.push(c.slot);
			for (i in 0...4)
				ints.push(haxe.io.FPHelper.floatToI32(i < c.values.length ? c.values[i] : i == 3 ? 1 : 0));
		}
		// The depth biases, as their floats' bits.
		ints.push(haxe.io.FPHelper.floatToI32(desc.depthBias == null ? 0 : desc.depthBias));
		ints.push(haxe.io.FPHelper.floatToI32(desc.depthSlopeBias == null ? 0 : desc.depthSlopeBias));
		var packed = haxe.ds.Vector.fromArrayCopy(ints);
		var handle = valid(GraphicsHandle.PIPELINE, GraphicsDeviceBridge.pipeline(cpp.Pointer.ofArray(packed.toData()).raw, ints.length));
		if (desc.indexed)
			indexedPipelines.set(handle, desc.shader);
		return handle;
	}

	public function isShaderReady(handle:Int):Bool {
		GraphicsHandle.expect(handle, GraphicsHandle.SHADER, "Invalid shader");
		if (!programs.exists(handle))
			throw "Invalid shader";
		return true;
	}

	public function disposeShader(handle:Int):Void {
		if (GraphicsDeviceBridge.disposeResource(3, GraphicsHandle.numberOf(handle, GraphicsHandle.SHADER, "Invalid shader")) != 1)
			throw "Invalid shader";
		programs.remove(handle);
		// The C disposed its pipelines too.
		for (pipeline => shader in indexedPipelines)
			if (shader == handle)
				indexedPipelines.remove(pipeline);
	}

	public function updateBuffer(handle:Int, data:Bytes, usedBytes:Int):Void {
		var buffer = GraphicsHandle.numberOf(handle, GraphicsHandle.BUFFER, "Invalid native upload");
		if (usedBytes > data.length || usedBytes < 0 || GraphicsDeviceBridge.update(buffer, pointer(data), usedBytes) != 1)
			throw "Invalid native upload";
	}

	public function appendBuffer(handle:Int, data:Bytes, usedBytes:Int):Int {
		var buffer = GraphicsHandle.numberOf(handle, GraphicsHandle.BUFFER, "Invalid native append");
		var at = usedBytes > data.length || usedBytes < 0 ? -1 : GraphicsDeviceBridge.append(buffer, pointer(data), usedBytes);
		if (at < 0)
			throw "Invalid native append";
		return at;
	}

	public function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
		return GraphicsDeviceBridge.maxTargetSamples(format);

	public function createRenderTarget(width:Int, height:Int, format:TextureFormat = Rgba8, depth:helix.platform.RenderTargetDepth = Buffer,
			msaaSampleCount:Int = 0, bottomRowFirst:Bool = false):Int {
		if (msaaSampleCount < 0)
			throw "Invalid native render target";
		if (depth == Texture && msaaSampleCount != 1)
			throw "Invalid native render target: a depth texture's target has 1 sample (msaaSampleCount 1)";
		// The count requested (0: the screen's), which the C rounds down to one the GPU supports for the format.
		return valid(GraphicsHandle.TEXTURE,
			GraphicsDeviceBridge.target(width, height, format, depth, msaaSampleCount == 0 ? GraphicsDeviceBridge.msaaSamples() : msaaSampleCount,
				bottomRowFirst ? 1 : 0));
	}

	public function getRenderTargetDepth(target:Int):Int {
		var depth = GraphicsDeviceBridge.targetDepth(GraphicsHandle.numberOf(target, GraphicsHandle.TEXTURE, "Invalid render target depth"));
		if (depth == 0)
			throw "Invalid render target depth: not a render target created with RenderTargetDepth.Texture";
		return GraphicsHandle.make(GraphicsHandle.TEXTURE, depth);
	}

	public function canRender(format:TextureFormat):Bool
		return GraphicsDeviceBridge.canRender(format) == 1;

	public function createShadowMap(size:Int, layerCount:Int):Int
		return valid(GraphicsHandle.TEXTURE, GraphicsDeviceBridge.shadowMap(size, layerCount));

	public function beginShadowPass(map:Int, layerIndex:Int):Void
		if (GraphicsDeviceBridge.beginShadow(GraphicsHandle.numberOf(map, GraphicsHandle.TEXTURE, "Invalid native shadow pass"), layerIndex) != 1)
			throw "Invalid native shadow pass";

	public function createTexture2dArray(width:Int, height:Int, layerCount:Int, levelCount:Int = 1):Int
		return valid(GraphicsHandle.TEXTURE, GraphicsDeviceBridge.textureArray(width, height, layerCount, levelCount));

	public function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
		if (GraphicsDeviceBridge.beginArray(GraphicsHandle.numberOf(handle, GraphicsHandle.TEXTURE, "Invalid native texture array pass"), layerIndex,
			levelIndex, red, green, blue, alpha) != 1)
			throw "Invalid native texture array pass";

	public function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
		if (GraphicsDeviceBridge.beginTarget(GraphicsHandle.numberOf(target, GraphicsHandle.TEXTURE, "Invalid native target pass"), red, green, blue,
			alpha) != 1)
			throw "Invalid native target pass";

	public function resumeTargetPass(target:Int):Void
		if (GraphicsDeviceBridge.resumeTarget(GraphicsHandle.numberOf(target, GraphicsHandle.TEXTURE, "Invalid native target pass")) != 1)
			throw "Invalid native target pass";

	public function endTargetPass():Void
		if (GraphicsDeviceBridge.endTarget() != 1)
			throw "A native target pass isn't open";

	public function beginFrame(width:Int, height:Int, clearColor:Int):Void {
		if (GraphicsDeviceBridge.begin(width, height, clearColor) != 1)
			throw "Invalid native pass";
	}

	public function applyScissor(x:Int, y:Int, w:Int, h:Int):Void
		if (GraphicsDeviceBridge.scissor(x, y, w, h, 1) != 1)
			throw "Invalid native scissor";

	public function resetScissor():Void
		if (GraphicsDeviceBridge.scissor(0, 0, 0, 0, 0) != 1)
			throw "A native pass isn't open";

	public function applyViewport(x:Int, y:Int, w:Int, h:Int):Void {
		if (GraphicsDeviceBridge.viewport(x, y, w, h) != 1)
			throw "Invalid native viewport";
	}

	public function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int,
			firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<Bytes>>):Void {
		var drawing = GraphicsHandle.numberOf(pipeline, GraphicsHandle.PIPELINE, "Invalid draw");
		// An index buffer is read, and so refused when of another kind, only by an indexed pipeline.
		var indices = 0;
		if (GraphicsHandle.kindOf(indexBuffer) == GraphicsHandle.BUFFER)
			indices = indexBuffer & GraphicsHandle.NUMBER_MASK;
		else if (indexedPipelines.exists(pipeline))
			throw "Invalid draw";
		var bytes = pack(uniforms);
		if (textureHandles.length < textures.length) {
			textureHandles = new haxe.ds.Vector<cpp.UInt32>(textures.length);
			textureModes = new haxe.ds.Vector<Int>(textures.length);
		}
		for (i in 0...textures.length) {
			textureHandles[i] = textureOrNone(textures[i], "Invalid draw texture");
			textureModes[i] = i < samplings.length ? samplings[i] : 0;
		}
		if (bufferHandles.length < buffers.length) {
			bufferHandles = new haxe.ds.Vector<cpp.UInt32>(buffers.length);
			bufferOffsetsPacked = new haxe.ds.Vector<Int>(buffers.length);
		}
		for (i in 0...buffers.length) {
			bufferHandles[i] = buffers[i] == 0 ? 0 : GraphicsHandle.numberOf(buffers[i], GraphicsHandle.BUFFER, "Invalid draw");
			bufferOffsetsPacked[i] = bufferOffsets != null && i < bufferOffsets.length ? bufferOffsets[i] : 0;
		}
		var drawn = GraphicsDeviceBridge.draw(drawing, cpp.Pointer.ofArray(bufferHandles.toData()).raw, cpp.Pointer.ofArray(bufferOffsetsPacked.toData()).raw,
			buffers.length, indices, firstElementIndex, elementCount, firstInstanceIndex, instanceCount, cpp.Pointer.ofArray(textureHandles.toData()).raw,
			cpp.Pointer.ofArray(textureModes.toData()).raw, textures.length, pointer(packed), bytes);
		if (drawn == -1)
			throw "Invalid native draw: a texture is the pass's own target, which a draw into it can't sample";
		if (drawn != 1)
			throw "Invalid native draw";
	}

	public function endFrame():Void
		GraphicsDeviceBridge.end();

	public function present():Void
		GraphicsDeviceBridge.present();

	public function canBeginFrame():Bool
		return true;

	public function readPixels(handle:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void {
		var texture = textureOrNone(handle, "Invalid texture to read");
		var width = GraphicsDeviceBridge.readWidth(texture),
			height = GraphicsDeviceBridge.readHeight(texture);
		if (handle != 0 && width == 0)
			throw "Invalid texture to read";
		if (width == 0) {
			failed("The frame hasn't ended");
			return;
		}
		var rgba = Bytes.alloc(width * height * 4);
		if (GraphicsDeviceBridge.readPixels(texture, cpp.Pointer.arrayElem(rgba.getData(), 0).raw) != 1)
			throw "Native read back failed";
		read(rgba, width, height);
	}

	public function disposeBuffer(handle:Int):Void
		if (GraphicsDeviceBridge.disposeResource(0, GraphicsHandle.numberOf(handle, GraphicsHandle.BUFFER, "Invalid buffer")) != 1)
			throw "Invalid buffer";

	public function disposeTexture(handle:Int):Void
		if (GraphicsDeviceBridge.disposeResource(1, GraphicsHandle.numberOf(handle, GraphicsHandle.TEXTURE, "Invalid texture")) != 1)
			throw "Invalid texture";

	public function disposePipeline(handle:Int):Void {
		if (GraphicsDeviceBridge.disposeResource(2, GraphicsHandle.numberOf(handle, GraphicsHandle.PIPELINE, "Invalid pipeline")) != 1)
			throw "Invalid pipeline";
		indexedPipelines.remove(handle);
	}
}
