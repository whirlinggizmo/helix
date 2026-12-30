import haxe.io.Bytes;
import helix.platform.*;

// Graphics that retains only which textures and buffers are live: handles counted up, every call accepted, a texture or buffer
// disposed twice (or never created) counted in `doubles`.
class CountingGraphics implements IGraphics {
	var next = 1;

	/** The textures created and not yet disposed. */
	public final textures = new Map<Int, Bool>();

	/** The buffers created and not yet disposed. */
	public final buffers = new Map<Int, Bool>();

	/** The shaders created and not yet disposed. */
	public final shaders = new Map<Int, Bool>();

	/** How many disposals were of a handle not live. */
	public var doubles = 0;

	/** How many textures were created (createTexture, createTextureFromImage, createCubeTexture). */
	public var textureCreations = 0;

	/** How many static and stream buffers were created. */
	public var bufferCreations = 0;

	/** How many render targets were created. */
	public var targetCreations = 0;

	/** How many data textures were created. */
	public var dataTextureCreations = 0;

	/** The data textures created and not yet disposed. */
	public final dataTextures = new Map<Int, Bool>();

	// The bytes each texture and buffer live contains: its levels', a render target's at 8 a texel, a buffer's.
	final bytes = new Map<Int, Float>();

	function made(live:Map<Int, Bool>, held = 0.):Int {
		var h = next++;
		live.set(h, true);
		bytes.set(h, held);
		return h;
	}

	static function levelBytes(levels:Array<Bytes>):Float {
		var total = 0.;
		for (level in levels)
			total += level.length;
		return total;
	}

	function sum(live:Map<Int, Bool>):Float {
		var total = 0.;
		for (h in live.keys())
			total += bytes.get(h);
		return total;
	}

	public var textureBytes(get, never):Float;

	function get_textureBytes():Float
		return sum(textures);

	public var bufferBytes(get, never):Float;

	function get_bufferBytes():Float
		return sum(buffers);

	function gone(live:Map<Int, Bool>, h:Int):Void
		if (!live.remove(h))
			doubles++;

	public function new() {}

	public var msaaSampleCount(get, never):Int;

	function get_msaaSampleCount():Int
		return 1;

	public var maxMsaaSampleCount(get, never):Int;

	function get_maxMsaaSampleCount():Int
		return 1;

	public var device(get, never):helix.platform.GraphicsDevice;

	function get_device():helix.platform.GraphicsDevice
		return {
			api: "",
			vendor: "",
			renderer: "",
			version: "",
			shadingLanguage: ""
		};

	// The levels of the last texture created with createTexture.
	public var lastLevels:Array<Bytes> = null;

	function handle():Int
		return next++;

	public function createTextureFromImage(image:helix.platform.IDecodedImage, mipmapped:Bool = false):Int
		return createTexture(image.width, image.height, [image.pixels()]);

	public function createTexture(width:Int, height:Int, levels:Array<Bytes>, format:TextureFormat = Rgba8):Int {
		textureCreations++;
		lastLevels = levels;
		return made(textures, levelBytes(levels));
	}

	public function createCubeTexture(size:Int, levels:Array<Bytes>, format:TextureFormat):Int {
		textureCreations++;
		return made(textures, levelBytes(levels));
	}

	public function createDataTexture(width:Int, height:Int):Int {
		dataTextureCreations++;
		return made(dataTextures, width * height * 16.);
	}

	public function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:Bytes):Void {}

	public function canSample(format:TextureFormat):Bool
		return true;

	public function createRenderTarget(width:Int, height:Int, format:TextureFormat = Rgba8, depth:RenderTargetDepth = Buffer, msaaSampleCount:Int = 0,
			bottomRowFirst:Bool = false):Int {
		targetCreations++;
		var target = made(textures, width * height * 8.);
		// A depth texture belongs to its target: its own handle, not a live texture of its own.
		if (depth == Texture)
			targetDepths.set(target, next++);
		return target;
	}

	/** The depth texture of each render target created with `RenderTargetDepth.Texture`, by the target's handle. */
	public final targetDepths = new Map<Int, Int>();

	public function getRenderTargetDepth(target:Int):Int {
		if (!targetDepths.exists(target))
			throw "Invalid render target depth";
		return targetDepths.get(target);
	}

	public function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
		return 1;

	public function canRender(format:TextureFormat):Bool
		return true;

	public function createShadowMap(size:Int, layerCount:Int):Int {
		var h = handle();
		shadowMaps.set(h, [size, layerCount]);
		return h;
	}

	public function createTexture2dArray(width:Int, height:Int, layerCount:Int, levelCount:Int = 1):Int
		return handle();

	public function disposeTexture(handle:Int):Void
		gone(dataTextures.exists(handle) ? dataTextures : textures, handle);

	public function createBuffer(capacityBytes:Int):Int {
		bufferCreations++;
		return made(buffers, capacityBytes);
	}

	public function createStaticBuffer(data:Bytes, bytes:Int, index:Bool):Int {
		bufferCreations++;
		return made(buffers, bytes);
	}

	public function updateBuffer(handle:Int, data:Bytes, usedBytes:Int):Void {}

	public function appendBuffer(handle:Int, data:Bytes, usedBytes:Int):Int
		return 0;

	public function disposeBuffer(handle:Int):Void
		gone(buffers, handle);

	public function createShader(source:ShaderSource):Int
		return made(shaders);

	public function isShaderReady(handle:Int):Bool
		return true;

	public function disposeShader(handle:Int):Void
		gone(shaders, handle);

	public function createPipeline(desc:PipelineDesc):Int {
		var h = handle();
		pipelines.set(h, desc);
		return h;
	}

	/** Gets each pipeline created, by its handle: what it was created from. */
	public final pipelines = new Map<Int, PipelineDesc>();

	/** Gets each shadow map created, by its handle: its size and layers. */
	public final shadowMaps = new Map<Int, Array<Int>>();

	public function disposePipeline(handle:Int):Void {}

	public function beginShadowPass(map:Int, layerIndex:Int):Void
		shadowPasses.push([map, layerIndex]);

	/** Gets each shadow pass begun: its shadow map and layer. */
	public final shadowPasses:Array<Array<Int>> = [];

	public function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {}

	public function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {}

	public function resumeTargetPass(target:Int):Void {}

	public function endTargetPass():Void {}

	public function beginFrame(width:Int, height:Int, clearColor:Int):Void {}

	public function applyViewport(x:Int, y:Int, w:Int, h:Int):Void {}

	public function applyScissor(x:Int, y:Int, w:Int, h:Int):Void {}

	public function resetScissor():Void {}

	/** The textures each draw bound, by slot, in order. */
	public final drawnTextures:Array<Array<Int>> = [];

	public function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int,
			firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<Bytes>>):Void
		drawnTextures.push(textures.copy());

	public function endFrame():Void {}

	public function present():Void {}

	/** How many of the next calls of canBeginFrame return false. */
	public var behind = 0;

	public function canBeginFrame():Bool
		return --behind < 0;

	public function readPixels(handle:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void {}

	public function dispose():Void {}
}
