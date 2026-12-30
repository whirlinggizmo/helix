import haxe.io.Bytes;
import helix.platform.*;

/** Stands in for the GPU in Gyre's allocation tests: it retains what a frame requires and records only counts, so a frame drawn through it
	allocates only what the renderer allocates. Its handles start at 1000, beyond the small integers hxcpp boxes ahead, so a handle
	boxed by the renderer is an allocation the tests see. */
class QuietGraphics implements IGraphics {
	var next = 1000;
	var appended = 0;

	/** Gets the draws performed since the last `forget`. */
	public var drawCount(default, null) = 0;

	/** Creates the stand-in. */
	public function new() {}

	/** Gets 4. */
	public var msaaSampleCount(get, never):Int;

	function get_msaaSampleCount():Int
		return 4;

	/** Gets 0. */
	public var textureBytes(get, never):Float;

	function get_textureBytes():Float
		return 0;

	/** Gets 0. */
	public var bufferBytes(get, never):Float;

	function get_bufferBytes():Float
		return 0;

	/** Gets 4. */
	public var maxMsaaSampleCount(get, never):Int;

	function get_maxMsaaSampleCount():Int
		return 4;

	/** Gets an empty description. */
	public var device(get, never):GraphicsDevice;

	function get_device():GraphicsDevice
		return {
			api: "",
			vendor: "",
			renderer: "",
			version: "",
			shadingLanguage: ""
		};

	/** Sets the count of draws to 0. */
	public function forget():Void
		drawCount = 0;

	public function createTextureFromImage(image:IDecodedImage, mipmapped:Bool = false):Int
		return next++;

	public function createTexture(width:Int, height:Int, levels:Array<Bytes>, format:TextureFormat = Rgba8):Int
		return next++;

	public function createCubeTexture(size:Int, levels:Array<Bytes>, format:TextureFormat):Int
		return next++;

	public function createDataTexture(width:Int, height:Int):Int
		return next++;

	public function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:Bytes):Void {}

	public function canSample(format:TextureFormat):Bool
		return true;

	public function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
		return 4;

	public function createRenderTarget(width:Int, height:Int, format:TextureFormat = Rgba8, depth:RenderTargetDepth = Buffer, msaaSampleCount:Int = 0,
			bottomRowFirst:Bool = false):Int
		return next++;

	public function getRenderTargetDepth(target:Int):Int
		return next++;

	public function canRender(format:TextureFormat):Bool
		return true;

	public function createShadowMap(size:Int, layerCount:Int):Int
		return next++;

	public function createTexture2dArray(width:Int, height:Int, layerCount:Int, levelCount:Int = 1):Int
		return next++;

	public function disposeTexture(handle:Int):Void {}

	public function createBuffer(capacityBytes:Int):Int
		return next++;

	public function createStaticBuffer(data:Bytes, bytes:Int, index:Bool):Int
		return next++;

	public function updateBuffer(handle:Int, data:Bytes, usedBytes:Int):Void {}

	public function appendBuffer(handle:Int, data:Bytes, usedBytes:Int):Int {
		var at = appended;
		appended += usedBytes;
		return at;
	}

	public function disposeBuffer(handle:Int):Void {}

	public function createShader(source:ShaderSource):Int
		return next++;

	public function isShaderReady(handle:Int):Bool
		return true;

	public function disposeShader(handle:Int):Void {}

	public function createPipeline(desc:PipelineDesc):Int
		return next++;

	public function disposePipeline(handle:Int):Void {}

	public function beginShadowPass(map:Int, layerIndex:Int):Void {}

	public function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {}

	public function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void {}

	public function resumeTargetPass(target:Int):Void {}

	public function endTargetPass():Void {}

	public function beginFrame(width:Int, height:Int, clearColor:Int):Void {}

	public function applyViewport(x:Int, y:Int, w:Int, h:Int):Void {}

	public function applyScissor(x:Int, y:Int, w:Int, h:Int):Void {}

	public function resetScissor():Void {}

	public function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int,
			firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<Bytes>>):Void
		drawCount++;

	// The next frame starts with every stream buffer empty: its passes before the screen's, then the screen's.
	public function endFrame():Void
		appended = 0;

	public function present():Void {}

	public function canBeginFrame():Bool
		return true;

	public function readPixels(handle:Int, read:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void
		failed("pixels aren't available here");

	public function dispose():Void {}
}
