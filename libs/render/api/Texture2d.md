# Texture2d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Texture2d.hx`](../src/helix/render/Texture2d.hx), `import helix.render.Texture2d;`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md), [`import helix.services.images.ImageData;`](../../services/api/ImageData.md), [`import helix.services.shaders.ShaderSharedTexture;`](../../services/api/ShaderSharedTexture.md).


Represents an image on the GPU, drawn as a sprite, read by a material, or bound to a shader.

`Renderer.createTexture` creates one from an `ImageData`; a `RenderTarget2d` is one that draws are rendered into. The application frees it with `dispose`. Texture coordinates range from 0 at its left and top to 1 at its right and bottom, as its image's rows are stored; a render target's the same way, its top the top of what was drawn into it, on every graphics adapter.

An application's own shader reads it through `sharedTexture`:

```haxe
values.shareTexture(shader.getSampler("noise"), noise.sharedTexture);
```

```haxe
var width(default, null):Int
var height(default, null):Int
var sampling(default, set):Sampling
var colorSpace:ColorSpace
final sharedTexture:ShaderSharedTexture
var handle(default, null):Int
var disposed(default, null):Bool
function update(image:ImageData, ?x:Int = 0, ?y:Int = 0):Void
function writeWhiteTexel(x:Int, y:Int):TextureRegion2d
function dispose():Void
```

- `width`: Gets the width, in texels.
- `height`: Gets the height, in texels.
- `sampling`: Gets or sets how its draws sample it: its filter, and how it wraps past its edges. Linear and clamped until set; `Sampling.NEAREST` suits pixel art. A change applies to the draws after it, an application's shader reading `sharedTexture` among them.
- `colorSpace`: Gets or sets how helix-render's own shaders read its texels: Auto until set, as the slot it occupies specifies (sRGB in a color slot, linear in a data slot). A custom shader receives its texels as they are, whatever this specifies.
- `sharedTexture`: Gets the texture as helix-services' shared texture, for an application's own shader to read: shared on its values (`ShaderValues.shareTexture`), it reads this texture with its `sampling`.
  helix-render updates it: its handle follows the texture through a copy created when a render target is drawn into again (`Renderer.beginTarget`) and through `RenderTarget2d.resize`, and its sampling follows `sampling`. It reads 0, not a texture, once the texture is disposed. A draw recorded reads it as it is when the draw is recorded.
- `handle`: Gets the platform's handle, for the operations only `IGraphics` performs with it (`readPixels`, which reads any texture back); 0 once disposed. A render target's changes when a pass copies it on write (`Renderer.beginTarget`) and when it is resized; read it when it is used, and bind it to a shader through `sharedTexture`.
- `disposed`: Gets a value indicating whether it has been disposed.
- `update`: Replaces a rectangle of its texels with an image's pixels, for the draws after it.
  - `image`: The pixels.
  - `x`: Optional. The left edge of the rectangle replaced, in texels; defaults to 0.
  - `y`: Optional. The top edge, in texels; defaults to 0.
  - throws `String`: A rectangle outside the texture, a render target, or a disposed texture.

  It is applied before the pass it is called in, so that pass's draws and the ones after read the new texels, and the passes before read the old (the platform's `updateTexture` is called between passes). Mipmaps aren't generated again.
- `writeWhiteTexel`: Sets one of its texels to opaque white and returns its region, for `Batch2d.shapeRegion`: shapes then draw from this texture, so they join one GPU draw with the sprites of a sheet or the text of a font's atlas, as raylib's `SetShapesTexture` has them.
  - `x`: The texel's column, from the left.
  - `y`: The texel's row, from the top.
  - returns: The texel's region, one texel square.
  - throws `String`: A texel outside the texture, a render target, or a disposed texture.

  The application names a texel that isn't read by any sprite (a corner of the sheet's padding). Shapes read the texel's center alone, at full size, so one texel is enough whatever the sampling, and the mipmaps, which remain unchanged, are never read for it.
- `dispose`: Frees the texture on the GPU, after the frame being recorded when it contains a draw of it. A second call doesn't do anything.
