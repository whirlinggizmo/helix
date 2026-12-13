# ScreenFrame

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/effects/ScreenFrame.hx`](../src/helix/render/effects/ScreenFrame.hx), `import helix.render.effects.ScreenFrame;`
Types of other libraries it names: [`import helix.services.shaders.ShaderValues;`](../../services/api/ShaderValues.md).


Represents what a screen effect draws from in a `PostProcess` chain, this frame: the frame it changes, its size, the time, and the intermediate targets it requested.

```haxe
final source:Texture2d
final width:Int
final height:Int
final time:Float
final intermediates:Array<RenderTarget2d>
function drawPass(values:ShaderValues, source:Texture2d, ?target:RenderTarget2d):Void
```

- `source`: Gets the frame the effect changes: the source, or the step before's result.
- `width`: Gets the frame's width, in pixels.
- `height`: Gets the frame's height, in pixels.
- `time`: Gets the seconds passed to `PostProcess.draw`.
- `intermediates`: Gets the effect's intermediate targets, in the order of its `ScreenEffect.intermediates`.
- `drawPass`: Draws a screen shader once over a whole target, reading a texture as `sourceTexture` (its size, in texels, as `sourceSize`) and `time`, filled by name over the values provided.
  - `values`: The values over the shader: a shader from `ScreenEffect.compileShader`, and its own uniforms.
  - `source`: The texture it reads.
  - `target`: Optional. The intermediate to draw into; the effect's result when omitted.

  Into an intermediate it is a target pass of its own, cleared to transparent black; omitted, it draws the effect's result where the chain draws it (only in `ScreenEffect.draw`).
