# CubeTexture

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/CubeTexture.hx`](../src/helix/render/CubeTexture.hx), `import helix.render.CubeTexture;`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md), [`import helix.services.shaders.ShaderSharedTexture;`](../../services/api/ShaderSharedTexture.md).


Represents a cube of six square images on the GPU, sampled by direction: a skybox an application's shader draws, or a reflection it reads (`samplerCube`).

`Renderer.createCubeTexture` creates one; an application's shader reads it through `sharedTexture` (`values.shareTexture(shader.getSampler("skybox"), cube.sharedTexture)`). The application frees it with `dispose`. An environment that lights materials is an `EnvironmentMap3d`, baked from a picture of all around.

```haxe
final size:Int
var sampling(default, set):Sampling
final sharedTexture:ShaderSharedTexture
var handle(default, null):Int
function dispose():Void
```

- `size`: Gets each face's width and height, in texels.
- `sampling`: Gets or sets how its draws sample it: `Sampling.LINEAR` until set, its mipmaps blended when it has them. A change applies to the draws after it.
- `sharedTexture`: Gets the cube as helix-services' shared texture, for an application's own shader's `samplerCube`: its handle and its `sampling`, updated by helix-render; 0, which doesn't name a texture, once disposed.
- `handle`: Gets the platform's handle, for what only `IGraphics` performs with it; 0 once disposed.
- `dispose`: Frees the cube on the GPU, after the frame being recorded when it contains a draw with it. A second call doesn't do anything.
