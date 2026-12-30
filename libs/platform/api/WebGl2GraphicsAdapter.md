# WebGl2GraphicsAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapter.hx`](../src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapter.hx), `import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter;`, implements `IGraphics`

Provides `IGraphics` on a canvas's WebGL2 context.

It builds programs from a `ShaderSource`'s GLSL ES 300 and pipelines from a `PipelineDesc`. A lost context (`Event.GraphicsLost`) is handled as `IGraphics` specifies: every call is ignored until the browser restores the context, when the adapter recreates programs, stream buffers, data textures, render targets, shadow maps and texture arrays under their handles from the descriptions it received, and discards textures and static buffers.

A draw sets only the GL state that differs from the last draw's. A layout with a static buffer is stored as a vertex array object, bound again when the same mesh is drawn, and a uniform block that differs from the last draw's is written to a buffer of its own, used in turn over three frames, so a write never waits on a draw still reading.

```haxe
function new(options:WebGl2GraphicsAdapterOptions)
var msaaSampleCount(get, never):Int
var maxMsaaSampleCount(get, never):Int
var device(get, never):GraphicsDevice
function createTexture(width:Int, height:Int, levels:Array<haxe.io.Bytes>, ?format:TextureFormat = Rgba8):Int
function createTextureFromImage(image:IDecodedImage, ?mipmapped:Bool = false):Int
function createDataTexture(width:Int, height:Int):Int
function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:haxe.io.Bytes):Void
function createCubeTexture(size:Int, levels:Array<haxe.io.Bytes>, format:TextureFormat):Int
function canSample(format:TextureFormat):Bool
function createBuffer(capacityBytes:Int):Int
function createStaticBuffer(data:haxe.io.Bytes, bytes:Int, index:Bool):Int
function updateBuffer(handle:Int, data:haxe.io.Bytes, usedBytes:Int):Void
function appendBuffer(handle:Int, data:haxe.io.Bytes, usedBytes:Int):Int
function createShader(source:ShaderSource):Int
function isShaderReady(handle:Int):Bool
function disposeShader(handle:Int):Void
function createPipeline(desc:PipelineDesc):Int
function disposePipeline(handle:Int):Void
function canRender(format:TextureFormat):Bool
var textureBytes(get, never):Float
var bufferBytes(get, never):Float
function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
function createRenderTarget(width:Int, height:Int, ?format:TextureFormat = Rgba8, ?depth:RenderTargetDepth = Buffer, ?msaaSampleCount:Int = 0, ?bottomRowFirst:Bool = false):Int
function getRenderTargetDepth(target:Int):Int
function createShadowMap(size:Int, layerCount:Int):Int
function beginShadowPass(map:Int, layerIndex:Int):Void
function createTexture2dArray(width:Int, height:Int, layerCount:Int, ?levelCount:Int = 1):Int
function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
function resumeTargetPass(target:Int):Void
function endTargetPass():Void
function beginFrame(width:Int, height:Int, clearColor:Int):Void
function applyScissor(x:Int, y:Int, w:Int, h:Int):Void
function resetScissor():Void
function applyViewport(x:Int, y:Int, w:Int, h:Int):Void
function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int, firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<haxe.io.Bytes>>):Void
function endFrame():Void
function present():Void
function canBeginFrame():Bool
function readPixels(handle:Int, read:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function disposeBuffer(handle:Int):Void
function disposeTexture(handle:Int):Void
function dispose():Void
```

- `new`: Creates the adapter on a canvas's WebGL2 context.
  - `options`: The canvas's id, its samples, whether its drawing buffer is preserved and whether it is transparent.
  - throws `String`: The page doesn't have a canvas with that id.
  - throws `GraphicsUnavailableException`: The browser doesn't have WebGL2.

  The context has a depth buffer without a stencil, and alpha only when transparent, its colors not premultiplied. When antialiased, the browser chooses the number of samples, nearly always 4.
