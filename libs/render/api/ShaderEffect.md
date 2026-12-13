# ShaderEffect

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/effects/ShaderEffect.hx`](../src/helix/render/effects/ShaderEffect.hx), `import helix.render.effects.ShaderEffect;`, extends `ScreenEffect`
Types of other libraries it names: [`import helix.services.shaders.ShaderValues;`](../../services/api/ShaderValues.md).


Represents a screen effect of one pass through an application's own shader, drawn over the whole frame: a fragment stage reading `sourceTexture`, `sourceSize` and `time` (filled by the chain), and its own values.

```haxe
var vignetteShader = ScreenEffect.compileShader("vignette.frag");
var vignette = new ShaderEffect(new ShaderValues(vignetteShader));
vignette.values.writeFloat(vignetteShader.getUniform("strength"), .4);
post.effects.push(vignette);
```

```haxe
function new(values:ShaderValues, ?linear:Bool = false)
final values:ShaderValues
```

- `new`: Creates an effect drawing through a shader.
  - `values`: The values over the shader.
  - `linear`: Optional. Whether it works on linear light, before the resolve; defaults to false.
- `values`: Gets the values it draws with: its shader, from `ScreenEffect.compileShader` or `compileShaderStages`, and the shader's own uniforms and textures, read at each `PostProcess.draw`.
