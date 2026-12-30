# IGraphics

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IGraphics.hx`](../src/helix/platform/IGraphics.hx), `import helix.platform.IGraphics;`

Defines the GPU as a platform's graphics adapter provides it, with its resources, its passes and one draw call.

Resources are textures of a few kinds, buffers, programs built from a `ShaderSource`, and pipelines created from a `PipelineDesc`. A frame is any number of passes into render targets and shadow maps, then the screen's pass from `beginFrame` to `endFrame`.

An adapter doesn't have information about its caller's programs, layouts or pipelines. The caller describes them as data. Whoever creates a handle disposes it, once. A handle includes its kind (a buffer, a texture of any kind, a program or a pipeline), and a call refuses a handle of another kind as unknown.

A call that cannot be performed throws before it has any effect.

**A lost context** (a page's `GraphicsLost`). While the context is lost, every call is accepted and doesn't have any effect: a creation returns a handle, a draw doesn't draw anything, `readPixels` fails. At `GraphicsRestored` the adapter has recreated, under the old handles, its programs, pipelines, render targets, shadow maps and texture arrays (their texels cleared), data textures and stream buffers (rewritten each frame anyway). Textures (`createTexture`, `createTextureFromImage`, `createCubeTexture`) and static buffers are lost, those created during the loss too, and their handles disposed: their owner creates them again from what it retains. Natively, a lost context (rare) is currently unrecoverable.

```haxe
function createTexture(width:Int, height:Int, levels:Array<haxe.io.Bytes>, ?format:TextureFormat = Rgba8):Int
function createTextureFromImage(image:IDecodedImage, ?mipmapped:Bool = false):Int
function createCubeTexture(size:Int, levels:Array<haxe.io.Bytes>, format:TextureFormat):Int
function createDataTexture(width:Int, height:Int):Int
function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:haxe.io.Bytes):Void
function canSample(format:TextureFormat):Bool
var msaaSampleCount(get, never):Int
var maxMsaaSampleCount(get, never):Int
var device(get, never):GraphicsDevice
var textureBytes(get, never):Float
var bufferBytes(get, never):Float
function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
function createRenderTarget(width:Int, height:Int, ?format:TextureFormat = Rgba8, ?depth:RenderTargetDepth = Buffer, ?msaaSampleCount:Int = 0, ?bottomRowFirst:Bool = false):Int
function getRenderTargetDepth(target:Int):Int
function canRender(format:TextureFormat):Bool
function createShadowMap(size:Int, layerCount:Int):Int
function createTexture2dArray(width:Int, height:Int, layerCount:Int, ?levelCount:Int = 1):Int
function disposeTexture(handle:Int):Void
function createBuffer(capacityBytes:Int):Int
function createStaticBuffer(data:haxe.io.Bytes, bytes:Int, index:Bool):Int
function updateBuffer(handle:Int, data:haxe.io.Bytes, usedBytes:Int):Void
function appendBuffer(handle:Int, data:haxe.io.Bytes, usedBytes:Int):Int
function disposeBuffer(handle:Int):Void
function createShader(source:ShaderSource):Int
function isShaderReady(handle:Int):Bool
function disposeShader(handle:Int):Void
function createPipeline(desc:PipelineDesc):Int
function disposePipeline(handle:Int):Void
function beginShadowPass(map:Int, layerIndex:Int):Void
function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
function resumeTargetPass(target:Int):Void
function beginTexture2dArrayPass(handle:Int, layerIndex:Int, levelIndex:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
function endTargetPass():Void
function beginFrame(width:Int, height:Int, clearColor:Int):Void
function applyViewport(x:Int, y:Int, w:Int, h:Int):Void
function applyScissor(x:Int, y:Int, w:Int, h:Int):Void
function resetScissor():Void
function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int, firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<haxe.io.Bytes>>):Void
function endFrame():Void
function present():Void
function canBeginFrame():Bool
function readPixels(handle:Int, read:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function dispose():Void
```

- `createTexture`: Uploads an image as a texture.
  - `width`: The width, in texels.
  - `height`: The height, in texels.
  - `levels`: The image with rows top first, then optionally its mipmaps. Each mipmap is half the size of the last, and at least 1. Each level is `format.levelBytes` of its size.
  - `format`: Optional. The texels' format; defaults to Rgba8.
  - returns: The texture's handle.
  - throws `String`: A size of 0 or less, an empty `levels`, a level of the wrong size, or a format this GPU cannot sample.

  Each draw chooses how the texture is sampled (`Sampling`).
- `createTextureFromImage`: Uploads a decoded image (`IImageDecoder.decodeForGpu`) as a texture, format Rgba8.
  - `image`: The decoded image.
  - `mipmapped`: Optional. Whether the texture has mipmaps, which the GPU computes from the image, down to 1 by 1; defaults to false. Each averages the texels of the last as they are stored, their alpha apart from their color. GPUs may round them differently.
  - returns: The texture's handle.
  - throws `String`: A disposed image.

  In a page the browser's decoded image is uploaded to the GPU as it is, without premultiplying or color conversion, so the texels are the file's as the native decoder reads them. The image is still the caller's to dispose.
- `createCubeTexture`: Uploads a cubemap.
  - `size`: Each face's width and height, in texels.
  - `levels`: Mip 0, then optionally its mips, each half the size of the last and at least 1. Each level contains its six faces in the order +X, -X, +Y, -Y, +Z, -Z, in GL's cube orientation, where a face's first row is its t = 0. Each face is `format.levelBytes` of its size.
  - `format`: The texels' format.
  - returns: The cubemap's handle.
  - throws `String`: A size of 0 or less, an empty `levels`, a level of the wrong size, or a format this GPU cannot sample.

  A cubemap is sampled at a texture slot like any texture. The sampling's filter applies and its wrap is ignored.
- `createDataTexture`: Creates a data texture of RGBA 32-bit floats, 16 bytes a texel.
  - `width`: The width, in texels.
  - `height`: The height, in texels.
  - returns: The data texture's handle.
  - throws `String`: A size of 0 or less, or larger than this GPU allows.

  A data texture is read texel by texel and never filtered, so its samplings are ignored. `updateTexture` populates it, whole.
- `updateTexture`: Replaces a rectangle of a texture's texels, for the draws after it.
  - `handle`: The texture: a `createTexture` texture of format Rgba8 or Rgba16f, or a data texture.
  - `x`: The rectangle's left edge, in texels.
  - `y`: The rectangle's top edge, in texels from the top row.
  - `width`: The rectangle's width, in texels.
  - `height`: The rectangle's height, in texels.
  - `data`: The rectangle's texels with rows top first, `format.levelBytes(width, height)` bytes of the texture's format, or 16 bytes a texel of little-endian floats for a data texture.
  - throws `String`: An unknown handle, a cube, render target, render target's depth texture or shadow map, a compressed format, a call inside a pass for a `createTexture` texture, a rectangle that is empty or not inside the texture (not all of a data texture), or data that is too short.

  A `createTexture` texture is updated outside a pass, any number of times a frame: draws in the passes before it read the old texels, and those after it the new. Only its top level changes; its mipmaps remain unchanged. A data texture is rewritten whole, the rectangle all of it, any number of times a frame, inside a pass or outside: each draw reads the latest.
- `canSample`: Returns whether this GPU samples textures of a format.
  - `format`: The format.
  - returns: True when textures of the format can be sampled.

  RGBA8 can always be sampled. The compressed formats can be sampled on GPUs that have them, and half floats where this GPU filters them.
- `msaaSampleCount`: Gets the number of multisampling samples per pixel that the screen is drawn with, or 1 without multisampling.
  It can be fewer than the window requested. A render target created with a sample count of 0 is drawn with the same number, where its format supports it.
- `maxMsaaSampleCount`: Gets the largest number of multisampling samples a window could request here, at most 8.
  A browser only enables or disables antialiasing, and chooses its own count. In a browser this is therefore the count the canvas has when antialiasing is on, which is 4 where the GPU supports 4, and 1 otherwise. A render target's limit is `getMaxRenderTargetMsaaSampleCount`.
- `device`: Gets the GPU and driver drawing, as the graphics API reports them, for an application to log or display.
  A browser may mask them: the adapter requests the unmasked names (`WEBGL_debug_renderer_info`) where the browser reports them, and otherwise has the browser's own, such as "WebKit WebGL".
- `textureBytes`: Gets the bytes the textures alive occupy on the GPU, for an application to display: each texture's levels (a cube's six faces), a data texture's texels at 16 bytes, a render target's texels, its samples when multisampled and its depth at 4 bytes a sample, a shadow map's layers at 4 bytes a texel, and a texture array's layers with their levels. The screen's own and what the GPU pads aren't counted.
  Natively a data texture written more than once a frame counts each copy it retains. In a page, a lost context's textures count until `GraphicsRestored`, and then only those recreated.
- `bufferBytes`: Gets the bytes the buffers alive occupy on the GPU, for an application to display: each static buffer's bytes and each stream buffer's capacity, or natively the space the adapter writes stream buffers in (with SDL_GPU, one buffer for them all; with GL, each one's and the copies a buffer written more than once a frame retains). What the GPU pads isn't counted. In a page, a lost context's buffers count until `GraphicsRestored`, and then only those recreated.
- `getMaxRenderTargetMsaaSampleCount`: Returns the largest number of multisampling samples a render target of a format can be drawn with here, at most 8.
  - `format`: The format.
  - returns: The largest sample count `createRenderTarget` creates for a target of the format.

  It is 1, 2, 4 or 8: 1 where this GPU cannot multisample the format, or cannot draw into it at all (`canRender`).
- `createRenderTarget`: Creates a render target, which is a texture that a target pass draws into.
  - `width`: The width, in texels.
  - `height`: The height, in texels.
  - `format`: Optional. The texels' format; defaults to Rgba8.
  - `depth`: Optional. Whether it has depth, and whether that is a buffer or a texture sampled after its passes; defaults to a buffer.
  - `msaaSampleCount`: Optional. The multisampling samples per texel requested: 1 to disable multisampling, or 0, the default, for the screen's (`msaaSampleCount`). It must be 1 with `RenderTargetDepth.Texture`.
  - `bottomRowFirst`: Optional. Whether it is stored bottom row first; defaults to false, top row first.
  - returns: The render target's handle.
  - throws `String`: A size of 0 or less, a format this GPU cannot draw into (`canRender`), a sample count below 0, or a sample count other than 1 with `RenderTargetDepth.Texture`.

  The target is sampled like any texture and stored top row first, or bottom row first when requested, as GL stores its framebuffers: what a pass draws at clip space's top is then sampled at v = 1, the same on every adapter. A target with depth has its own depth buffer, or with `RenderTargetDepth.Texture` a depth texture a shader samples after its passes (`getRenderTargetDepth`). Its depth and how many samples it is drawn with are chosen apart, except that a target whose depth is a texture has one sample. A target of more than one sample is drawn into its samples, which are resolved into the texture at the end of each pass; a target of one sample is drawn into the texture itself. The count requested is rounded down to the nearest that this GPU draws the format with: 1, 2, 4 or 8, at most `getMaxRenderTargetMsaaSampleCount(format)`. A count the GPU can't draw with is never refused. What a target contains after a pass, its samples and depth too, lasts until a `beginTargetPass` clears it, so `resumeTargetPass` draws over it in a later pass or frame. A new target contains transparent black and the farthest depth.
- `getRenderTargetDepth`: Returns the depth texture of a render target created with `RenderTargetDepth.Texture`, for a shader to sample after the target's pass.
  - `target`: The render target, as a `createRenderTarget` handle.
  - returns: The depth texture's handle, the same each call.
  - throws `String`: A handle that is not a render target created with `RenderTargetDepth.Texture`.

  A program reads it through a `sampler2D`: the red channel contains the depth drawn, 0 nearest to 1 farthest, as GL's window depth stores it, on every adapter; the other channels are undefined. Its rows are stored as the target's are. It is read nearest, its sampling's filter, mipmaps and anisotropy ignored and its wrap used. A new target's depth texture contains the farthest depth.

  A draw into the target refuses its depth texture, as it refuses the target. The depth texture is disposed with the target, and `disposeTexture` refuses it alone.
- `canRender`: Returns whether this GPU draws into, blends over and filters render targets of a format.
  - `format`: The format.
  - returns: True when render targets of the format can be drawn into.

  RGBA8 always can. RGBA16F can where float targets exist, which is nearly always natively, and in a browser through EXT_color_buffer_float. A compressed format never can.
- `createShadowMap`: Creates a shadow map, which is a depth texture of layers that shadow passes draw into.
  - `size`: Each layer's width and height, in texels.
  - `layerCount`: The number of layers.
  - returns: The shadow map's handle.
  - throws `String`: A size or layer count of 0 or less, or larger than this GPU allows.

  A program that declares a shadow texture samples it through a comparison sampler that is linear, less or equal, and clamped to its edge. The slot's sampling is ignored. The map's rows are stored bottom first, as GL's are, so clip space's -1 to 1 is its 0 to 1.
- `createTexture2dArray`: Creates an array of textures of one size, format Rgba8, which passes draw into (`beginTexture2dArrayPass`).
  - `width`: Each layer's width, in texels.
  - `height`: Each layer's height, in texels.
  - `layerCount`: The number of layers.
  - `levelCount`: Optional. The number of levels each layer has: 1, the default, for the full size alone, and one more for each mipmap, half the size of the last.
  - returns: The array's handle.
  - throws `String`: A size, layer count or level count of 0 or less, a size or layer count larger than this GPU allows, or more levels than the size has.

  A program samples it through a `sampler2DArray`, a layer at a time, by the slot's sampling. Each layer is stored top row first, and a new one contains transparent black at every level. Every GPU has at least 256 layers.
- `disposeTexture`: Frees a texture of any kind.
  - `handle`: The texture.
  - throws `String`: An unknown handle, or a render target's depth texture.

  A render target's depth texture (`getRenderTargetDepth`) is disposed with its target.
- `createBuffer`: Creates a stream vertex buffer, populated each frame by `updateBuffer`.
  - `capacityBytes`: The capacity, in bytes, which must be a positive multiple of 4.
  - returns: The buffer's handle.
  - throws `String`: A capacity that is not a positive multiple of 4.
- `createStaticBuffer`: Creates an immutable buffer of vertices or indices.
  - `data`: The contents.
  - `bytes`: The number of bytes of data to use, which must be a positive multiple of 4.
  - `index`: Whether the buffer contains uint32 indices (little-endian) rather than vertices.
  - returns: The buffer's handle.
  - throws `String`: A size that is not a positive multiple of 4.
- `updateBuffer`: Replaces a stream buffer's contents for the draws after it.
  - `handle`: The stream buffer.
  - `data`: The new contents.
  - `usedBytes`: The number of bytes of data to use.
  - throws `String`: A call outside a pass, an unknown handle, a size out of range, or a buffer appended to this frame.

  It must be called inside a pass, and can be called any number of times a frame. A buffer drawn into a target and then into the screen is uploaded twice. A buffer a frame has appended to (`appendBuffer`) can't be updated until the next frame.
- `appendBuffer`: Adds bytes to the end of a stream buffer, so draws can read each range from its own offset.
  - `handle`: The stream buffer.
  - `data`: The bytes to add.
  - `usedBytes`: The number of bytes of data to use, which must be a multiple of 4.
  - returns: The byte offset in the buffer where the bytes were written, which is a multiple of 4. Pass it in a draw's `bufferOffsets`.
  - throws `String`: A call outside a pass, an unknown handle, a size out of range, bytes that don't fit in the buffer's capacity, or a buffer updated this frame.

  A frame starts with every stream buffer empty. Each call writes after the bytes the frame's earlier calls wrote, and the earlier bytes remain unchanged, so a draw after any call can read any range written so far. It must be called inside a pass, and can be called any number of times a frame. A buffer is either appended to or updated (`updateBuffer`) in a frame, not both. An adapter may set aside the buffer's whole capacity of its upload space for the frame, at the first call.
- `disposeBuffer`: Frees a buffer.
  - `handle`: The buffer.
  - throws `String`: An unknown handle.
- `createShader`: Builds a program for pipelines to use.
  - `source`: The program, with the dialect this adapter compiles, its attributes by slot, its uniform blocks, and its textures. Each texture is a plain, cube, shadow or data texture.
  - returns: The program's handle.
  - throws `String`: Natively, a program that does not build, with the compiler's log.

  A page doesn't wait here: a browser builds the programs created one after another together. `createPipeline` waits for its program, so a page that creates several calls `isShaderReady` before it. Natively the program is built before the call returns.
- `isShaderReady`: Returns whether a program is built, so that `createPipeline` doesn't wait for it.
  - `handle`: The program.
  - returns: True when it is built.
  - throws `String`: An unknown handle, or a program that does not build, with the compiler's log.

  A page doesn't wait here, unless its browser doesn't report whether a program is built (`KHR_parallel_shader_compile`): it then waits, and returns true. Natively it is always true.
- `disposeShader`: Frees a program, disposing the pipelines created with it first.
  - `handle`: The program.
  - throws `String`: An unknown handle.
- `createPipeline`: Creates a pipeline.
  - `desc`: What the pipeline fixes for its draws.
  - returns: The pipeline's handle.
  - throws `String`: An unknown program, one that does not build, with the compiler's log, or a description this adapter cannot create.
- `disposePipeline`: Frees a pipeline.
  - `handle`: The pipeline.
  - throws `String`: An unknown handle.
- `beginShadowPass`: Starts a depth-only pass into one layer of a shadow map, for depth-only pipelines.
  - `map`: The shadow map, as a `createShadowMap` handle.
  - `layerIndex`: The index of the layer to draw into.
  - throws `String`: A call inside a pass, a handle that is not a shadow map, or a layer it does not have.

  The layer is cleared to the farthest depth, and the viewport is set to all of it. The pass precedes the screen's and is outside any other. `endTargetPass` ends it.
- `beginTargetPass`: Starts a pass into a render target.
  - `target`: The render target, as a `createRenderTarget` handle.
  - `red`: The clear color's red.
  - `green`: The clear color's green.
  - `blue`: The clear color's blue.
  - `alpha`: The clear color's alpha.
  - throws `String`: A call inside a pass, or a handle that is not a render target.

  The target is cleared to the color as its texels store it. That is 0 to 1 in an RGBA8 target, and can be beyond 1 in a half-float one. Its depth, if it has one, is cleared to the farthest, and the viewport is set to all of it. The pass precedes the screen's and is outside any other. `endTargetPass` ends it.
- `resumeTargetPass`: Starts a pass into a render target that retains what the target contains: its texels, and its depth if it has one.
  - `target`: The render target, as a `createRenderTarget` handle.
  - throws `String`: A call inside a pass, or a handle that is not a render target.

  It is `beginTargetPass` without the clear: the viewport is set to all of the target, and the pass precedes the screen's and is outside any other. `endTargetPass` ends it.
- `beginTexture2dArrayPass`: Starts a pass into one level of one layer of a texture array.
  - `handle`: The array, as a `createTexture2dArray` handle.
  - `layerIndex`: The index of the layer to draw into.
  - `levelIndex`: The index of the level to draw into, 0 for the full size.
  - `red`: The clear color's red.
  - `green`: The clear color's green.
  - `blue`: The clear color's blue.
  - `alpha`: The clear color's alpha.
  - throws `String`: A call inside a pass, a handle that is not a texture array, or a layer or level it does not have.

  That level is cleared to the color, and the viewport is set to all of it. The other layers and levels are retained. The pass doesn't have depth or multisampling. It precedes the screen's and is outside any other. `endTargetPass` ends it.
- `endTargetPass`: Ends the pass that `beginTargetPass`, `resumeTargetPass`, `beginShadowPass` or `beginTexture2dArrayPass` started.
  - throws `String`: Such a pass isn't open.

  Its target can be sampled from then on.
- `beginFrame`: Starts the frame's screen pass, after its target passes.
  - `width`: The framebuffer's width, in framebuffer pixels.
  - `height`: The framebuffer's height, in framebuffer pixels.
  - `clearColor`: The clear color, as 0xAARRGGBB.
  - throws `String`: A call inside a pass, or a size of 0 or less.

  The framebuffer is cleared to the color and the farthest depth, and the viewport is set to all of it.
- `applyViewport`: Sets the rectangle that the following draws occupy.
  - `x`: The left edge, in framebuffer pixels.
  - `y`: The bottom edge, in framebuffer pixels from the bottom.
  - `w`: The width, in framebuffer pixels.
  - `h`: The height, in framebuffer pixels.
  - throws `String`: A call outside a frame, or a size of 0 or less.
- `applyScissor`: Clips the following draws to a rectangle, until `resetScissor` or the end of the pass.
  - `x`: The left edge, in framebuffer pixels.
  - `y`: The bottom edge, in framebuffer pixels from the bottom.
  - `w`: The width, in framebuffer pixels.
  - `h`: The height, in framebuffer pixels.
  - throws `String`: A call outside a pass, or a size below 0.

  A pass begins unclipped.
- `resetScissor`: Removes the clip that `applyScissor` set, for the rest of the pass.
  - throws `String`: A call outside a pass.
- `draw`: Draws through a pipeline.
  - `pipeline`: The pipeline.
  - `buffers`: The buffer for each of the pipeline's buffers, by index, or 0 for a gap. Each is a `createBuffer` handle as this frame's upload wrote it, or a `createStaticBuffer` handle.
  - `bufferOffsets`: The byte offset in each of `buffers` where its data starts, so draws can read different ranges of one buffer. Null, or a buffer past the array's end, is 0. An offset is a multiple of 4. The draw's elements and instances are counted from it, and must end inside the buffer's bytes, written this frame or static: a vertex buffer's at `firstElementIndex` plus `elementCount` records for a pipeline that isn't indexed, an instanced buffer's at `firstInstanceIndex` plus `instanceCount`. An indexed pipeline's vertex data is read from the offset by index, without a base vertex. It applies to vertex and instanced buffers alike.
  - `indexBuffer`: For an indexed pipeline, a static index buffer. Otherwise it is ignored.
  - `firstElementIndex`: The index of the first element drawn: its first vertex, or for an indexed pipeline its first index.
  - `elementCount`: The number of elements drawn: vertices, or for an indexed pipeline indices.
  - `firstInstanceIndex`: The index of the first instance drawn: the first record of the instanced buffers.
  - `instanceCount`: The number of instances.
  - `textures`: The texture bound at each of the program's texture slots, by slot. A slot provided 0, or past the array's end, reads a clear 1x1 texture of its kind, for a texture the program declares and doesn't read.
  - `samplings`: How each texture is sampled, by slot. A shadow map, data texture or render target's depth texture is sampled as its kind requires.
  - `uniforms`: The bytes of each uniform block at its declared size, by stage and slot: the vertex stage's slot n at index n, the fragment stage's at 4 + n, a block both stages read at both (`ShaderBlock`); null at an index the program doesn't have a block for.
  - throws `String`: Anything invalid, before drawing: a texture that is the pass's own target among them, or an offset out of range.

  Only whole primitives are drawn. A pipeline without buffers draws `elementCount` vertices without any data, so one triangle over the viewport is three vertices. An attribute the program declares that isn't fed by any buffer reads the pipeline's constant for its slot, or (0, 0, 0, 1) (`PipelineDesc.attributeConstants`). The uniform the pipeline names is flipped as its `ClipFlip` specifies, in the adapter's own copy of the block. A program's `helix_fragCoordY`, the uniform the shader compiler adds to a fragment stage that reads `gl_FragCoord` or `dFdy`, is written in the adapter's own copy too. A texture that is the open pass's own target (the render target drawn into, its depth texture, or the shadow map whose layer is drawn into) is refused, as sampling what a pass draws into is undefined.
- `endFrame`: Ends the screen's pass and the frame, and submits it.
  - throws `String`: A screen pass isn't open.

  `present` displays the frame. Between the two calls, the frame can be read back with `readPixels(0)`, and the caller can perform other work.
- `present`: Displays the frame that `endFrame` submitted, and waits for the display's refresh.
  Natively the wait paces the caller's loop. In a page it sends the frame's work to the GPU and doesn't wait, because the browser displays the frame when the frame's callback returns.
- `canBeginFrame`: Returns whether the GPU is ready for another frame.
  - returns: True when a frame can begin.

  In a page, this is false while the GPU is far behind: once it hasn't finished a frame within 250 ms, it has at most three to finish at a time, until it finishes each within 100 ms for a second. A page that skips its frame then responds sooner, as fewer frames wait on the GPU. It is never false for more than a second. Natively it is always true, as `present` waits instead.
- `readPixels`: Reads a texture, a render target, or the frame just ended, back from the GPU.
  - `handle`: An RGBA8 `createTexture` texture (its top level), an RGBA8 render target, or 0 for the frame `endFrame` just ended.
  - `read`: Receives the pixels and their width and height. The pixels are `width * height * 4` bytes of RGBA8, with rows top first: a texture's or render target's as it is stored, its first row first, so a target stored bottom row first reads bottom row first.
  - `failed`: Receives why the pixels can't be read, which is that a frame hasn't ended since the last `beginFrame`.
  - throws `String`: A call inside a pass, or a handle that isn't one of these.

  It waits for the GPU, so it suits screenshots and checks, not every frame. A texture or render target is read as the passes so far have drawn it. The frame `endFrame` ended must be read before `present`, and in a page before the frame's callback returns. One of `read` or `failed` is called once, on the main thread. It is called during the call, or later on a GPU that reads back asynchronously.
- `dispose`: Releases the adapter.
  It is called after every handle the adapter created is disposed, and before its window is closed.
