# RenderTarget2d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/RenderTarget2d.hx`](../src/helix/render/RenderTarget2d.hx), `import helix.render.RenderTarget2d;`, extends `Texture2d`
Types of other libraries it names: [`import helix.platform.TextureFormat;`](../../platform/api/TextureFormat.md).


Represents a texture that draws are rendered into: a pass between `Renderer.beginTarget` and `Renderer.endTarget` draws into it, and it is then drawn or sampled like any texture.

`Renderer.createRenderTarget` creates one. Its format specifies what it contains: an RGBA8 target sRGB values, as the screen does, an RGBA16F one linear light, which may exceed 1 and blends linearly; the batches' own shaders write each its kind (`Batch2d`, `Batch3d`). Drawn or sampled, its texels are what it contains, so an RGBA16F target reaches the screen through `PostProcess.draw`, which exposes, tone maps and encodes it. It is sampled the right way up, as an image is: v 0 at the top of what was drawn into it, on every graphics adapter.

A pass into it starts cleared, or retains what it contains (`Renderer.beginTarget`). Its multisampling is its own (`msaaSampleCount`, the screen's unless another is passed to `Renderer.createRenderTarget`), whatever its depth, and is resolved at the end of each pass; with `TargetDepth.Texture` its depth can be sampled after it.

**Read, then drawn into again.** A draw reads the target as it is at that point of the frame's recording. A pass begun into it after something read it is rendered into a fresh copy that replaces it (copy on write, `Renderer.beginTarget`), so a screen draw recorded before displays it as it was, as raylib's frame does. Its `handle` changes then; `sharedTexture` follows.

```haxe
var minimap = renderer.createRenderTarget(256, 256);
renderer.beginTarget(minimap, 0xff000000);
batch.beginCamera(mapCamera);
drawWorld(batch);
batch.end();
renderer.endTarget();
batch.begin();
batch.drawTexture(minimap, 16, 16);
batch.end();
```

```haxe
final format:TextureFormat
final depth:TargetDepth
final msaaSampleCount:Int
final depthTexture:Null<Texture2d>
function resize(width:Int, height:Int):Void
```

- `format`: Gets the texels' format.
- `depth`: Gets the depth it has.
- `msaaSampleCount`: Gets the number of multisampling samples per pixel it is drawn with, 1 when it isn't multisampled: what was passed to `Renderer.createRenderTarget`, or the screen's, as this GPU allows it. It is retained through a copy and a resize.
- `depthTexture`: Gets its depth as a texture, read as a float from 0 (near) to 1 (far) after each pass into it, for effects that read depth; null unless it was created with `TargetDepth.Texture`. It follows the target through a copy and a resize.
- `resize`: Changes its size, as for a window resized: it then contains transparent black, and its depth the farthest.
  - `width`: The width, in texels.
  - `height`: The height, in texels.
  - throws `String`: A size of 0 or less, a size this GPU can't create, a pass into it open, or a disposed target.

  Draws recorded this frame before the call read it as it was; its old texture is freed after the frame. Its `handle` changes, and `sharedTexture` follows.
