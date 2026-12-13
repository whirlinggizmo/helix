# ShaderSharedTexture

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderSharedTexture.hx`](../src/helix/services/shaders/ShaderSharedTexture.hx), `import helix.services.shaders.ShaderSharedTexture;`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md).


Represents a texture many values read, as a scene's shadow map or a white fallback, changeable at any time and observed at once by every values sharing it (`IShaderValues.shareTexture`), whatever their shader.

```haxe
var shadowMap = new ShaderSharedTexture(graphics.createShadowMap(2048, 1));
scene.shareTexture("shadowMap", shadowMap);   // every material drawn in the scene reads it
shadowMap.texture = largerMap;                                        // every sharer reads the new one from its next draw
```

```haxe
function new(?texture:Int = 0, ?sampling:Sampling)
var texture:Int
var sampling:Sampling
```

- `new`: Creates a shared texture.
  - `texture`: Optional. The texture, or 0 when there isn't one; defaults to 0.
  - `sampling`: Optional. How it is sampled; defaults to `Sampling.LINEAR`.
- `texture`: Gets or sets the texture, as an `IGraphics` handle, or 0 when there isn't one. The handle is trusted, as `writeTexture`'s is.
- `sampling`: Gets or sets how it is sampled; `Sampling.LINEAR` by default.
