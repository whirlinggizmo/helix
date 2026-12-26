# ShaderSamplerKind

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/shaders/ShaderSamplerKind.hx`](../src/helix/services/shaders/ShaderSamplerKind.hx), `import helix.services.shaders.ShaderSamplerKind;`

Specifies what kind of texture a sampler reads, from its GLSL type, as `IGraphics` creates them.

- `ShaderSamplerKind.Texture2d`: A `sampler2D`: an image or a render target (`IGraphics.createTexture`, `createRenderTarget`).
- `ShaderSamplerKind.Cube`: A `samplerCube`: a cubemap (`IGraphics.createCubeTexture`).
- `ShaderSamplerKind.Texture2dArray`: A `sampler2DArray`: a texture array (`IGraphics.createTexture2dArray`).
- `ShaderSamplerKind.Shadow`: A `sampler2DArrayShadow`: a shadow map read through a comparison sampler (`IGraphics.createShadowMap`).
- `ShaderSamplerKind.Data`: A `sampler2D` the code reads only with `texelFetch`: a data texture, never filtered (`IGraphics.createDataTexture`). `textureSize` is a query, not a read, so a sampler using it remains `Data`; any `texture` call classifies it as `Texture2d`.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Texture2d, Cube): what Std.string, interpolation and trace show.
