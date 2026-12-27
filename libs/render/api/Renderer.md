# Renderer

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Renderer.hx`](../src/helix/render/Renderer.hx), `import helix.render.Renderer;`
Types of other libraries it names: [`import helix.geometry.MeshData;`](../../geometry/api/MeshData.md), [`import helix.platform.IDecodedImage;`](../../platform/api/IDecodedImage.md), [`import helix.platform.IGraphics;`](../../platform/api/IGraphics.md), [`import helix.platform.TextureFormat;`](../../platform/api/TextureFormat.md), [`import helix.services.fonts.FontData;`](../../services/api/FontData.md), [`import helix.services.images.ImageData;`](../../services/api/ImageData.md), [`import helix.services.models.ModelData;`](../../services/api/ModelData.md).


Provides drawing over the platform's graphics: the textures, meshes and fonts an application draws with, and the frame they are drawn in, pass by pass.

An application constructs one over its `IGraphics`, then a `Batch2d` and a `Batch3d` over it for what it draws, and `DrawList2d`s and `DrawList3d`s for drawing it records once and replays. Each frame it calls `beginFrame`, draws through its batches (and into render targets between `beginTarget` and `endTarget`), and calls `endFrame`, then the platform's `IGraphics.present` itself. The renderer doesn't run a loop or read a clock.

A frame is recorded as it is drawn and reaches the GPU at `endFrame`: every render target's pass first, in the order they were begun, then the screen's. In each pass, draws are drawn in the order they were called. A draw that reads a target (a sprite of it, a material's texture, a shader's sampler, `PostProcess.draw`) reads it as it is at that point of the recording: the passes into it begun before the draw, and not those after. A target drawn into again after something read it receives a fresh texture for the new pass (`beginTarget`), so the earlier draw retains the old, as raylib's render textures behave.

**Shaders.** The renderer builds every shader its batches, materials and effects draw with on the GPU (helix-services' `ShaderPrograms`, its own), when the frame is drawn at `endFrame`, before the frame's first pass, so a shader drawn for the first time mid-frame is built then; a shader replaced in place (`Shaders.watch`) is built again there too. An application watching shader files calls `Shaders.prepareFrame` before `beginFrame`.

What `createX` creates is the application's, and the application frees it with its `dispose()`. It may be created at any time, outside a frame or in one; created in a frame, it may be drawn in that frame. The renderer doesn't count or share anything: a texture a material names is not owned by the material, and disposing one that a material still names causes that material's draws to throw. Something disposed while the frame being recorded contains a draw of it is freed after `endFrame`. `dispose` frees everything still retained.

```haxe
var renderer = new Renderer(graphics);
var batch = new Batch2d(renderer);
var ship = renderer.createTexture(shipImage);
// each frame:
renderer.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff101820);
batch.begin();
batch.drawTexture(ship, 100, 80);
batch.end();
renderer.endFrame();
graphics.present();
```

```haxe
function new(graphics:IGraphics)
final graphics:IGraphics
var viewportWidth(default, null):Int
var viewportHeight(default, null):Int
var inFrame(default, null):Bool
var exposure(default, set):Float
var toneMapping:ToneMapping
function createTexture(image:ImageData):Texture2d
function createTextureFromImage(image:IDecodedImage):Texture2d
function createTextureMipmapped(image:ImageData):Texture2d
function createRenderTarget(width:Int, height:Int, ?format:TextureFormat = Rgba8, ?depth:TargetDepth = Buffer, ?msaaSampleCount:Int):RenderTarget2d
function createCubeTexture(faces:Array<ImageData>):CubeTexture
function createCubeTextureMipmapped(faces:Array<ImageData>):CubeTexture
function createMesh(mesh:MeshData, ?updatedOften:Bool = false):GpuMesh
function createModel(model:ModelData, ?colorSpace:ColorSpace = Auto):GpuModel
function createModelMipmapped(model:ModelData, ?colorSpace:ColorSpace = Auto):GpuModel
function createEnvironmentMap(bake:EnvironmentBake3d):EnvironmentMap3d
function createFont(font:FontData):GpuFont
function beginFrame(width:Int, height:Int, ?clearColor:Int):Void
function endFrame():Void
function beginTarget(target:RenderTarget2d, ?clearColor:Int):Void
function endTarget():Void
function clearTarget(color:Int):Void
function applyViewport(x:Int, y:Int, width:Int, height:Int):Void
function resetViewport():Void
function applyScissor(x:Int, y:Int, width:Int, height:Int):Void
function resetScissor():Void
function dispose():Void
```

- `new`: Creates a renderer over the graphics.
  - `graphics`: The graphics to draw with.

  It creates only what every batch shares: a white texture, the vertex buffers, and the programs it builds shaders into. Each batch creates its own default shaders when it is constructed, so an application includes the shaders of the batches it uses.
- `graphics`: Gets the graphics it draws with.
- `viewportWidth`: Gets the width of the current pass's viewport, in pixels: the screen's framebuffer pixels or the target's texels. It is what a `Batch2d` without a camera measures in, and what a `Batch3d` reads its aspect from. 0 outside a frame.
- `viewportHeight`: Gets the height of the current pass's viewport, in pixels. 0 outside a frame.
- `inFrame`: Gets a value indicating whether a frame is being recorded: from `beginFrame` until `endFrame`.
- `exposure`: Gets or sets the exposure, in stops: each one doubles linear light before it is tone mapped. 0 until set.
  It and `toneMapping` are the one pair every lit draw is mapped to the screen by. Into an sRGB target (RGBA8, the screen), `Batch3d`'s lit shaders apply them as they draw, read at each `Batch3d.begin`; into an RGBA16F target the batch writes linear light and `PostProcess.draw` applies them in its resolve, read at each call. A value that isn't finite is treated as 0.
- `toneMapping`: Gets or sets how exposed linear light is mapped into the 0 to 1 an sRGB target stores: Neutral until set. Read as `exposure` is.
- `createTexture`: Uploads an image as a texture, without mipmaps.
  - `image`: The image. Its pixels are copied, so it may be changed or discarded after.
  - returns: The texture, sampled linearly and clamped until its `sampling` is set; `Sampling`'s anisotropy sharpens it at grazing angles. `createTextureMipmapped` creates one that shrinks without shimmering.
  - throws `String`: An image larger than this GPU allows.
- `createTextureFromImage`: Uploads an image decoded for the GPU (helix-services' `Images.decodeForGpu`) as a texture, without mipmaps: in a page the browser's image is passed to the GPU unchanged, its pixels never stored here.
  - `image`: The decoded image. It remains with the caller, which disposes it once uploaded.
  - returns: The texture, sampled linearly and clamped until its `sampling` is set, as `createTexture` returns one.
  - throws `String`: An image larger than this GPU allows.
- `createTextureMipmapped`: Uploads an image as a texture with its mipmaps, generated on the CPU (helix-services' `ImageData.getMipmaps`), so it shrinks without shimmering.
  - `image`: The image. Its pixels are copied, so it may be changed or discarded after.
  - returns: The texture, sampled linearly and clamped until its `sampling` is set, its mipmaps blended (`MipmapFilter.Linear`); `Sampling`'s anisotropy sharpens it at grazing angles.
  - throws `String`: An image larger than this GPU allows.
- `createRenderTarget`: Creates a render target: a texture that draws can go into, between `beginTarget` and `endTarget`.
  - `width`: The width, in texels.
  - `height`: The height, in texels.
  - `format`: Optional. The texels' format: Rgba8, storing sRGB values as the screen does, or Rgba16f, storing linear light, where `IGraphics.canRender` allows it; defaults to Rgba8.
  - `depth`: Optional. Its depth: absent, a buffer, or a buffer sampled after the pass; defaults to a buffer.
  - `msaaSampleCount`: Optional. The multisampling samples per pixel it is drawn with, resolved into the texture at the end of each pass, whatever its depth: 1 when it isn't multisampled; the screen's (`IGraphics.msaaSampleCount`) when omitted, so its edges are smooth where the screen's are. Clamped to 1 to `IGraphics.maxMsaaSampleCount`, and to 1 where this GPU cannot multisample the format. raylib's render textures are 1, with depth.
  - returns: The render target, containing transparent black until drawn into.
  - throws `String`: A size of 0 or less, or a format this GPU cannot draw into.
- `createCubeTexture`: Uploads six square images as a cube texture, without mipmaps, for an application's own shader to sample by direction (`samplerCube`).
  - `faces`: The faces, in the order +X, -X, +Y, -Y, +Z, -Z, as a cube's faces are seen from inside it, each the same size. Their pixels are copied.
  - returns: The cube texture, sampled linearly. `createCubeTextureMipmapped` creates one with mipmaps.
  - throws `String`: Not six faces, faces not square and alike, or larger than this GPU allows.
- `createCubeTextureMipmapped`: Uploads six square images as a cube texture with each face's mipmaps, generated on the CPU, for an application's own shader to sample by direction (`samplerCube`).
  - `faces`: The faces, in the order +X, -X, +Y, -Y, +Z, -Z, as a cube's faces are seen from inside it, each the same size. Their pixels are copied.
  - returns: The cube texture, sampled linearly.
  - throws `String`: Not six faces, faces not square and alike, or larger than this GPU allows.
- `createMesh`: Uploads a mesh's vertices and indices.
  - `mesh`: The mesh: positions, and its normals, texture coordinates, tangents, colors, joints and weights when it has them.
  - `updatedOften`: Optional. Whether it will be updated often, as each frame for vertices moved on the CPU; defaults to false.
  - returns: The uploaded mesh.
  - throws `String`: A mesh without positions, or whose arrays do not match its vertex count.

  The mesh's arrays are copied, so it may be changed or discarded after; `GpuMesh.update` sends it again. Its positions are retained on the CPU, and a skinned mesh's joints and weights, with each joint's box of the vertices it moves, for culling and `GpuMesh.computeBounds`.
- `createModel`: Uploads a model: each mesh, each image as a texture without mipmaps, as raylib's `LoadModel` creates them, and each material as a `Material3d` over them; `createModelMipmapped` creates its textures with mipmaps.
  - `model`: The model, as helix-services' `Models` reads it.
  - `colorSpace`: Optional. How the file's color factors and vertex colors are read. `Auto`, the default, as the format specifies: glTF's are linear, its factors encoded to sRGB for the materials' 0xAARRGGBB colors and its vertex colors read as linear (`Material3d.colorSpace` Linear); an OBJ file's are sRGB. `Srgb` reads them as stored, as raylib does: each factor times 255 into the color unconverted, and the materials' `colorSpace` Srgb, so base color, texture and vertex color are multiplied as stored and an unlit model with `toneMapped` off displays the file's numbers in an sRGB target as raylib does. `Linear` reads every file's as linear.
  - returns: The uploaded model, which owns its meshes and textures.

  An image that is null (one the model couldn't read) doesn't produce a texture, and a material naming it draws without it. A mesh without a material in the file receives one more material, white, at the end of `materials`. Each texture's `colorSpace` is set from the slot it occupies. Where helix-formats' `GltfMaterial` provides them, its alpha mode, cutoff and double-sidedness become `blend`, `alphaCutoff` and `cull`, its textures' samplers their `sampling`, its texture transform `textureTransform`, and its KHR_materials_clearcoat, sheen, specular, ior and emissive_strength values the material's; otherwise opaque, uncut, back faces culled, linear and repeated, and without the extensions. An OBJ file's materials are shaded `Phong` from their Ks and Ns. Meshes retain their morph targets.

  Each image is sent to the GPU once, moved out of the model (`EncodedImageData.takeDecoded`) and disposed once sent: a second GpuModel of the same model doesn't have any textures. One GpuModel may be drawn any number of times.
- `createModelMipmapped`: Uploads a model as `createModel` does, its textures created with mipmaps (`createTextureMipmapped`, from each image's pixels), as three.js creates them.
  - `model`: The model, as helix-services' `Models` reads it.
  - `colorSpace`: Optional. How the file's color factors and vertex colors are read, as `createModel` accepts it; `Auto` by default.
  - returns: The uploaded model, which owns its meshes and textures.
- `createEnvironmentMap`: Uploads a finished environment bake: its prefiltered and background cubes, and its irradiance.
  - `bake`: The bake, `done`.
  - returns: The environment map.
  - throws `String`: A bake not done, or a GPU that can't sample half floats (`IGraphics.canSample(Rgba16f)`).

  The first also creates the BRDF table every environment map shares.
- `createFont`: Uploads a font's atlas, so its text can be drawn.
  - `font`: The font, as helix-services' `Fonts` creates it.
  - returns: The font, ready to draw and measure with.

  A bitmap font's atlas is sampled nearest, the others' linearly.
- `beginFrame`: Starts recording a frame, with the screen's pass.
  - `width`: The framebuffer's width, in framebuffer pixels (`IWindow.framebufferWidth`).
  - `height`: The framebuffer's height, in framebuffer pixels.
  - `clearColor`: Optional. The color the screen is cleared to, as 0xAARRGGBB; opaque black when omitted.
  - throws `String`: A frame already being recorded, or a size of 0 or less.

  With a color, the screen is cleared to it and the farthest depth. Omitted, the application doesn't clear anything: the screen starts as the platform starts a frame, opaque black with the farthest depth (`IGraphics.beginFrame` clears every frame, and a swap chain need not retain the last frame's pixels), so a raylib layer's `ClearBackground` is `clearTarget`, and one recorded before any draw of the pass doesn't cost anything past the platform's own clear. The viewport is all of it.

  A frame may draw only into render targets, without anything in the screen's pass: `endFrame` draws them, and `IGraphics.present`, if the application calls it, presents the screen as cleared, its color or black.
- `endFrame`: Ends the frame and draws it: the shaders it draws with built where they aren't, then each shadow pass, each render target's pass, in the order begun, and the screen's, then `IGraphics.endFrame`.
  - throws `String`: A call outside a frame, a batch still open, a target pass not ended, or a shader the GPU refused, with the compiler's log.

  The frame is then submitted but not presented: the application calls `IGraphics.present`, and may read it back first (`IGraphics.readPixels(0, ...)`, or helix-services' `Screenshots.frameEnded`).
- `beginTarget`: Starts a pass into a render target: the draws after it go into the target, until `endTarget`.
  - `target`: The render target.
  - `clearColor`: Optional. The color it is cleared to, as 0xAARRGGBB; it retains what it contains when omitted.
  - throws `String`: A call outside a frame, a target pass already open, a batch open, or a disposed target.

  With a color, the target is cleared to it (decoded to linear light in an RGBA16F target, so it appears as provided once resolved without tone mapping), and its depth to the farthest; omitted, the target retains what it contains, its texels and its depth, as a painting, trails or raylib's render textures do. The viewport is all of it and the draws aren't clipped. Drawing the target into itself throws.

  **A target read earlier in the frame is copied on write.** When a draw recorded before this call reads the target, the pass draws into a fresh texture of the same size and format, which becomes the target's texture (`Texture2d.handle` and `sharedTexture` follow it): containing a copy of what the target contained when the color is omitted, or cleared to the color provided. The earlier draw reads the old texture, so a screen draw displays the target as it was when the draw was recorded, as raylib's frame does. The old texture is freed after the frame; a target read and redrawn each frame costs one more texture of its size, and a copy when not cleared.
- `endTarget`: Ends the target pass, returning to the screen's: its viewport and clip as they were before `beginTarget`.
  - throws `String`: A call without a target pass open, or a batch still open.
- `clearTarget`: Clears the current pass to a color: what was drawn into it before is discarded, and its depth is the farthest again.
  - `color`: The color, as 0xAARRGGBB.
  - throws `String`: A call outside a frame.

  It is recorded where it is called, a batch open or not: the draws before it, the open batch's among them, are discarded, and those after it are drawn over the color, as raylib's `ClearBackground` between two draws. An open batch stays open, its draw state unchanged. The whole pass is cleared, whatever the viewport.
- `applyViewport`: Sets the rectangle of the current pass that the following draws occupy, until `resetViewport` or the pass's end.
  - `x`: The left edge, in the pass's pixels from its left.
  - `y`: The top edge, in the pass's pixels from its top.
  - `width`: The width, in pixels.
  - `height`: The height, in pixels.
  - throws `String`: A call outside a frame, a batch open, or a size of 0 or less.

  A `Batch2d` without a camera then measures from the viewport's top left, and a `Batch3d` reads its aspect from it, so a split screen or a design size fitted to the window (helix-services' `Window.viewportX` and the rest) is drawn by setting it. It applies at the next `begin` of a batch, and setting it while a batch is open throws.
- `resetViewport`: Sets the viewport back to the whole pass.
  - throws `String`: A call outside a frame, or a batch open.
- `applyScissor`: Clips the following draws to a rectangle of the current pass, until `resetScissor` or the pass's end.
  - `x`: The left edge, in the pass's pixels from its left.
  - `y`: The top edge, in the pass's pixels from its top.
  - `width`: The width, in pixels; 0 clips everything.
  - `height`: The height, in pixels; 0 clips everything.
  - throws `String`: A call outside a frame, or a size below 0.

  It may be set while a batch is open; the draws before it are not clipped by it.
- `resetScissor`: Removes the clip that `applyScissor` set.
  - throws `String`: A call outside a frame.
- `dispose`: Frees everything created through it that the application hasn't disposed, then its own textures and buffers.
  It is called before `IGraphics.dispose`, outside a frame.
