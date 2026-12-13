# IShaderValues

[Back to the library](README.md)

*interface* in [`libs/services/src/helix/services/shaders/IShaderValues.hx`](../src/helix/services/shaders/IShaderValues.hx), `import helix.services.shaders.IShaderValues;`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md).


Defines what values for a whole program contain besides uniforms: textures, and the blocks and textures they share. `ShaderValues` and `ShaderVariantValues` implement it.

Sharing on a values created over a base (`ShaderValues.base`) is its own; what it doesn't share itself it reads from its base, so sharing once on a scene's defaults shares on every values created over them, before or after.

```haxe
var scene(get, set):Null<ShaderScene>
function writeTexture(sampler:ShaderSampler, texture:Int, ?sampling:Sampling):Void
function writeSamplerValue(sampler:ShaderSampler, value:ShaderValue):Void
function shareTexture(sampler:ShaderSampler, shared:ShaderSharedTexture):Void
function unshareTexture(sampler:ShaderSampler):Void
function shareBlock(block:ShaderBlockValues):Void
function unshareBlock(blockName:String):Void
function findSharedBlock(blockName:String):Null<ShaderBlockValues>
```

- `scene`: Gets or sets the scene the values read shared blocks and textures from when they don't share them and their base doesn't either, or null for their base's. Changing it doesn't copy anything (`ShaderScene`).
- `writeTexture`: Writes the texture a sampler reads, and how.
  - `sampler`: The sampler.
  - `texture`: The texture, as an `IGraphics` handle of the sampler's kind, or 0 when there isn't one.
  - `sampling`: Optional. How it is sampled; defaults to `Sampling.LINEAR`.

  The handle is trusted: it is passed to `IGraphics.draw` as it is, so a layer above that provides textures checks they are alive. A shadow map or a data texture is sampled as its kind requires, whatever the sampling.
- `writeSamplerValue`: Writes a sampler from a value stored as data, as a by-name layer's table stores a texture beside its uniforms.
  - `sampler`: The sampler.
  - `value`: A `ShaderValue.Texture`.
  - throws `String`: A value of another case.
- `shareTexture`: Sets a sampler to read a shared texture, until `unshareTexture`, in place of a texture written.
  - `sampler`: The sampler.
  - `shared`: The shared texture.
- `unshareTexture`: Stops a sampler reading a shared texture.
  - `sampler`: The sampler.
- `shareBlock`: Sets the shader's block of a shared block's name to read the shared block's bytes, until `unshareBlock`. A block of that name already shared is replaced, as a shadow pass's values swap the camera's block for the light's.
  - `block`: The shared block.
  - throws `String`: A shader that doesn't name a shared block of that name, or a set where it isn't named by any variant (`ShaderOptions.shared`).
- `unshareBlock`: Stops sharing a block of a name; it then reads its base's, or doesn't read anything, and a draw throws until one is shared.
  - `blockName`: The block's name.
- `findSharedBlock`: Returns the shared block a block of a name reads now: its own, or its base's.
  - `blockName`: The block's name.
  - returns: The shared block, or null when one isn't shared.
