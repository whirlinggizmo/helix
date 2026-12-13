# ShaderVariantValues

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderVariantValues.hx`](../src/helix/services/shaders/ShaderVariantValues.hx), `import helix.services.shaders.ShaderVariantValues;`, extends `ShaderUniformValues`, implements `IShaderValues`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md).


Represents values for every variant of a set at once, as a material's: written once, and packed for each variant a draw uses.

`getValues` creates the values for a variant the first time a draw requests them, from everything written so far, over the variant's values of the base when there is one (its unwritten blocks the base's by reference, as `ShaderValues` has them), and retains them; each value written after is written to every variant's values created, each handle resolved once per variant. A handle the variant doesn't declare (a skinned variant's `boneMatrices` on a plain one) is retained and skipped. Values aren't copied by name when a draw switches between variants. A typed class (`ShaderValueClasses.buildVariants`) returns its own typed values for each variant, so a draw's own uniforms retain their types.

A draw's own uniforms (the model's matrix, its bones) are placed on a draw values over the variant's values (`ShaderValues.base`), never on the material's: a material-wide write then can't reach them.

```haxe
var defaults = new ShaderVariantValues(lit);
var red = new ShaderVariantValues(lit, defaults);
red.writeColor(lit.getUniform("baseColor"), 0xffd04040);
drawn.base = red.getValues(skinned);         // the renderer's draw values for the skinned variant
drawn.writeMatrix(model, transform);
```

```haxe
function new(variants:ShaderVariants, ?base:ShaderVariantValues)
final variants:ShaderVariants
final base:Null<ShaderVariantValues>
var scene(get, set):Null<ShaderScene>
function getValues(features:ShaderFeatures):ShaderValues
function getShaderValues(shader:Shader):ShaderValues
function writeTexture(sampler:ShaderSampler, texture:Int, ?sampling:Sampling):Void
function writeSamplerValue(sampler:ShaderSampler, value:ShaderValue):Void
function shareTexture(sampler:ShaderSampler, shared:ShaderSharedTexture):Void
function unshareTexture(sampler:ShaderSampler):Void
function shareBlock(block:ShaderBlockValues):Void
function unshareBlock(blockName:String):Void
function findSharedBlock(blockName:String):Null<ShaderBlockValues>
function deleteValues():Void
```

- `new`: Creates values for every variant of a set.
  - `variants`: The set.
  - `base`: Optional. Values of the same set to read what these don't write or share from, as a scene's defaults.
  - throws `String`: A base of another set.
- `variants`: Gets the variants these are values for.
- `base`: Gets the values these read what they haven't written or shared from, variant by variant, or null.
- `scene`: Gets or sets the scene every variant's values read shared blocks and textures from when they don't share them and their base doesn't either, or null for their base's. Changing it doesn't copy anything.
- `getValues`: Returns the values for the variant with a combination of features, created the first time and maintained in step after.
  - `features`: The combination.
  - returns: Its values, the same each call; a typed class's own typed values.
  - throws `String`: A combination not compiled.
- `getShaderValues`: Returns the values for one variant, created the first time and maintained in step after.
  - `shader`: A variant of the set (`ShaderVariants.getShader`).
  - returns: Its values, the same each call.
  - throws `String`: A shader that isn't one of the set's.
- `writeTexture`: Writes the texture a sampler reads, and how, in every variant that samples it.
  - `sampler`: The sampler.
  - `texture`: The texture, as an `IGraphics` handle, or 0 when there isn't one.
  - `sampling`: Optional. How it is sampled; defaults to `Sampling.LINEAR`.
- `writeSamplerValue`: Writes a sampler from a value stored as data (`ShaderValue.Texture`).
  - `sampler`: The sampler.
  - `value`: A `ShaderValue.Texture`.
  - throws `String`: A value of another case.
- `shareTexture`: Sets a sampler to read a shared texture in every variant that samples it.
  - `sampler`: The sampler.
  - `shared`: The shared texture.
- `unshareTexture`: Stops a sampler reading a shared texture in every variant.
  - `sampler`: The sampler.
- `shareBlock`: Shares a block on every variant's values, created and to be created, replacing one of that name shared before.
  - `block`: The shared block.
  - throws `String`: A set where the block isn't named shared by any of its variants.
- `unshareBlock`: Stops sharing a block of a name on every variant's values.
  - `blockName`: The block's name.
- `findSharedBlock`: Returns the shared block a block of a name reads now: its own, or its base's.
  - `blockName`: The block's name.
  - returns: The shared block, or null.
- `deleteValues`: Removes every written value, texture and share, in every variant, so everything reads its base's again.
