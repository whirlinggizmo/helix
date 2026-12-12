# ShaderSampler

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderSampler.hx`](../src/helix/services/shaders/ShaderSampler.hx), `import helix.services.shaders.ShaderSampler;`

Represents a texture a shader samples, retrieved once by name, which `writeTexture` and `shareTexture` accept.

`getSampler` and `findSampler` (`IShaderHandles`) return it. The same name returns the same handle each time, updated in place when its shader is reloaded, and it works on values of any shader, resolved there once by name. A sampler array (`uniform sampler2D maps[4]`) is refused while the application builds: every adapter binds one texture a slot.

A sampler without a texture reads the platform's clear texture of its kind (`IGraphics.draw`): 0 in every channel for 2D, cube, array and data textures, and for a shadow map one cleared to the farthest depth, so a comparison reads lit (1). A render target sampled in a later pass reads the right way up on every adapter (stored top row first, texture coordinates from 0 at the top).

A texture handle is an `Int`, so the values can't determine its kind: one of another kind than `kind` is the application's mistake, which `IGraphics.draw` refuses.

```haxe
final name:String
var kind(default, null):ShaderSamplerKind
var slot(default, null):Int
var active(default, null):Bool
var declared(default, null):Bool
```

- `name`: Gets the name it is retrieved by: its GLSL name, or the name `Shader.withNames` assigned it.
- `kind`: Gets the kind of texture it reads.
- `slot`: Gets its texture slot in its shader, as `IGraphics.draw`'s `textures` contains it; on a set's handle, the first variant's.
- `active`: Gets a value indicating whether its shader's code samples it, as the compiler determines; one unsampled is still reflected and bound.
- `declared`: Gets a value indicating whether its shader declares it now: false after a reload removed it, or in a variant without it.
