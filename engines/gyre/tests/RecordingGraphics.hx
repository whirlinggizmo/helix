import haxe.io.Bytes;
import helix.platform.*;

/** Stands in for the GPU in Gyre's tests: what the renderer requests of it recorded as lines of text (passes, viewports,
	scissors, updates, draws), the buffers uploaded, the textures, buffers and pipelines it retains, and each stream buffer's bytes as last uploaded, so a test
	reads the vertices a draw submitted, and its second buffer's (a run of sprites' records). A draw of a texture or a buffer it doesn't
	retain, and a disposal of one, throw, and `loseContext` discards what a lost context does. */
class RecordingGraphics implements IGraphics {
	var next = 1;
	var appended = new Map<Int, Bool>();

	/** Gets what was requested, in order, one line each. */
	public final log:Array<String> = [];

	/** Gets the draws performed, in order: their pipeline's description, buffers, range, textures, samplings and uniform blocks as
		submitted. */
	public final draws:Array<{
		pipeline:PipelineDesc,
		buffers:Array<Int>,
		bufferOffsets:Array<Int>,
		indexBuffer:Int,
		first:Int,
		count:Int,
		firstInstance:Int,
		instanceCount:Int,
		textures:Array<Int>,
		data:Array<Null<Bytes>>,
		samplings:Array<Sampling>,
		uniforms:Array<Null<Bytes>>,
		vertices:Null<Bytes>,
		instances:Null<Bytes>
	}> = [];

	/** Gets the textures retained, by handle: their width and height. */
	public final textures = new Map<Int, {width:Int, height:Int, target:Bool}>();

	/** Gets each buffer's bytes as last uploaded or created, by handle. */
	public final buffers = new Map<Int, Bytes>();

	/** Gets the buffers whose bytes were uploaded since `forget`, in order, a handle an upload: each static buffer created, and each stream
		buffer updated or appended to. */
	public final uploaded:Array<Int> = [];

	/** Gets the pipelines retained, by handle. */
	public final pipelines = new Map<Int, PipelineDesc>();

	/** Gets the programs retained, by handle. */
	public final shaders = new Map<Int, ShaderSource>();

	/** Creates the stand-in. */
	public function new() {}

	/** Gets 4. */
	public var msaaSampleCount(get, never):Int;

	function get_msaaSampleCount():Int
		return 4;

	/** Gets 4. */
	public var textureBytes(get, never):Float;

	function get_textureBytes():Float
		return 0;

	public var bufferBytes(get, never):Float;

	function get_bufferBytes():Float
		return 0;

	public var maxMsaaSampleCount(get, never):Int;

	function get_maxMsaaSampleCount():Int
		return 4;

	public var device(get, never):helix.platform.GraphicsDevice;

	function get_device():helix.platform.GraphicsDevice
		return {
			api: "",
			vendor: "",
			renderer: "",
			version: "",
			shadingLanguage: ""
		};

	/** Forgets what was recorded. */
	public function forget():Void {
		log.resize(0);
		draws.resize(0);
		uploaded.resize(0);
	}

	public function createTextureFromImage(image:helix.platform.IDecodedImage, mipmapped:Bool = false):Int
		return createTexture(image.width, image.height, [image.pixels()]);

	public function createTexture(width:Int, height:Int, levels:Array<Bytes>, format:TextureFormat = Rgba8):Int {
		textures.set(next, {width: width, height: height, target: false});
		lostWithContext.set(next, true);
		return next++;
	}

	public function createCubeTexture(size:Int, levels:Array<Bytes>, format:TextureFormat):Int {
		textures.set(next, {width: size, height: size, target: false});
		lostWithContext.set(next, true);
		return next++;
	}

	// The textures and static buffers a lost context discards, by handle.
	final lostWithContext = new Map<Int, Bool>();

	/** Loses the context as a page's GPU does before `GraphicsRestored`: the textures and the static buffers are discarded with their
		handles, and the programs, pipelines, shadow maps, data textures and stream buffers retained under theirs. */
	public function loseContext():Void {
		for (handle in lostWithContext.keys()) {
			textures.remove(handle);
			buffers.remove(handle);
		}
		lostWithContext.clear();
		log.push('context lost');
	}

	public function createDataTexture(width:Int, height:Int):Int {
		textures.set(next, {width: width, height: height, target: false});
		return next++;
	}

	/** Gets each texture's bytes as last updated, by handle. */
	public final textureData = new Map<Int, Bytes>();

	public function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:Bytes):Void {
		log.push('update $handle $x $y $width $height');
		textureData.set(handle, data.sub(0, data.length));
	}

	public function canSample(format:TextureFormat):Bool
		return true;

	/** Gets 4 for every format. */
	public function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
		return 4;

	public function createRenderTarget(width:Int, height:Int, format:TextureFormat = Rgba8, depth:RenderTargetDepth = Buffer, msaaSampleCount:Int = 0,
			bottomRowFirst:Bool = false):Int {
		textures.set(next, {width: width, height: height, target: true});
		log.push('target $next $width $height samples $msaaSampleCount');
		return next++;
	}

	public function getRenderTargetDepth(target:Int):Int {
		var t = textures.get(target);
		textures.set(next, {width: t.width, height: t.height, target: false});
		return next++;
	}

	public function canRender(format:TextureFormat):Bool
		return true;

	public function createShadowMap(size:Int, layerCount:Int):Int {
		textures.set(next, {width: size, height: size, target: true});
		log.push('shadow map $next $size $layerCount');
		return next++;
	}

	public function createTexture2dArray(width:Int, height:Int, layerCount:Int, levelCount:Int = 1):Int {
		textures.set(next, {width: width, height: height, target: true});
		log.push('texture array $next $width x $height $layerCount $levelCount');
		return next++;
	}

	public function disposeTexture(handle:Int):Void {
		if (!textures.exists(handle))
			throw 'unknown texture $handle';
		textures.remove(handle);
		lostWithContext.remove(handle);
		log.push('dispose texture $handle');
	}

	public function createBuffer(capacityBytes:Int):Int {
		buffers.set(next, Bytes.alloc(capacityBytes));
		return next++;
	}

	public function createStaticBuffer(data:Bytes, bytes:Int, index:Bool):Int {
		buffers.set(next, data.sub(0, bytes));
		lostWithContext.set(next, true);
		uploaded.push(next);
		return next++;
	}

	public function updateBuffer(handle:Int, data:Bytes, usedBytes:Int):Void {
		if (!active)
			throw 'updateBuffer outside a pass';
		buffers.set(handle, data.sub(0, usedBytes));
		uploaded.push(handle);
	}

	public function appendBuffer(handle:Int, data:Bytes, usedBytes:Int):Int {
		if (!active)
			throw 'appendBuffer outside a pass';
		var before = appended.exists(handle) ? buffers.get(handle) : Bytes.alloc(0),
			grown = Bytes.alloc(before.length + usedBytes);
		grown.blit(0, before, 0, before.length);
		grown.blit(before.length, data, 0, usedBytes);
		buffers.set(handle, grown);
		appended.set(handle, true);
		uploaded.push(handle);
		return before.length;
	}

	public function disposeBuffer(handle:Int):Void {
		if (!buffers.exists(handle))
			throw 'unknown buffer $handle';
		buffers.remove(handle);
		lostWithContext.remove(handle);
	}

	public function createShader(source:ShaderSource):Int {
		shaders.set(next, source);
		newShaders.push(next);
		return next++;
	}

	/** Gets or sets how many of the programs are ready, in the order created since `forgetShaders`: every one by default. */
	public var readyShaderCount:Int = 1000000;

	/** Gets the programs created since `forgetShaders`, in order. */
	public final newShaders:Array<Int> = [];

	/** Forgets the programs created, which are then ready. */
	public function forgetShaders():Void
		newShaders.resize(0);

	public function isShaderReady(handle:Int):Bool
		return newShaders.indexOf(handle) < readyShaderCount;

	public function disposeShader(handle:Int):Void
		shaders.remove(handle);

	public function createPipeline(desc:PipelineDesc):Int {
		pipelines.set(next, desc);
		return next++;
	}

	public function disposePipeline(handle:Int):Void
		pipelines.remove(handle);

	var active = false;

	public function beginShadowPass(map:Int, layerIndex:Int):Void {
		active = true;
		log.push('shadow $map $layerIndex');
	}

	public function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {
		active = true;
		log.push('array $handle $layerIndex $levelIndex');
	}

	public function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {
		active = true;
		log.push('begin target $target clear ${Math.round(red * 255)} ${Math.round(green * 255)} ${Math.round(blue * 255)} ${Math.round(alpha * 255)}');
	}

	public function resumeTargetPass(target:Int):Void {
		active = true;
		log.push('resume target $target');
	}

	public function endTargetPass():Void {
		active = false;
		log.push('end target');
	}

	public function beginFrame(width:Int, height:Int, clearColor:Int):Void {
		active = true;
		log.push('begin screen $width $height clear ${StringTools.hex(clearColor, 8)}');
	}

	public function applyViewport(x:Int, y:Int, w:Int, h:Int):Void
		log.push('viewport $x $y $w $h');

	public function applyScissor(x:Int, y:Int, w:Int, h:Int):Void
		log.push('scissor $x $y $w $h');

	public function resetScissor():Void
		log.push('reset scissor');

	public function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int,
			firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<Bytes>>):Void {
		if (!active)
			throw 'draw outside a pass';
		for (t in textures)
			if (t != 0 && !this.textures.exists(t))
				throw 'draw of unknown texture $t';
		for (b in buffers)
			if (b != 0 && !this.buffers.exists(b))
				throw 'draw of unknown buffer $b';
		if (indexBuffer != 0 && !this.buffers.exists(indexBuffer))
			throw 'draw of unknown index buffer $indexBuffer';
		draws.push({
			pipeline: pipelines.get(pipeline),
			buffers: buffers.copy(),
			bufferOffsets: bufferOffsets == null ? [] : bufferOffsets.copy(),
			indexBuffer: indexBuffer,
			first: firstElementIndex,
			count: elementCount,
			firstInstance: firstInstanceIndex,
			instanceCount: instanceCount,
			textures: textures.copy(),
			data: [for (t in textures) textureData.get(t)],
			samplings: samplings.copy(),
			uniforms: [for (u in uniforms) u == null ? null : u.sub(0, u.length)],
			vertices: buffers.length > 0 && this.buffers.exists(buffers[0]) ? this.buffers.get(buffers[0]) : null,
			instances: buffers.length > 1 && this.buffers.exists(buffers[1]) ? this.buffers.get(buffers[1]) : null});
		log.push('draw ${pipelines.get(pipeline).primitive} $elementCount textures ${textures.join(",")}');
	}

	public function endFrame():Void {
		active = false;
		// The next frame starts with every stream buffer empty: its passes before the screen's, then the screen's.
		appended.clear();
		log.push('end screen');
	}

	public function present():Void {}

	public function canBeginFrame():Bool
		return true;

	public function readPixels(handle:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void
		failed("pixels aren't available here");

	public function dispose():Void {}
}
