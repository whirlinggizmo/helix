# ShaderValues

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderValues.hx`](../src/helix/services/shaders/ShaderValues.hx), `import helix.services.shaders.ShaderValues;`, extends `ShaderUniformValues`, implements `IShaderValues`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md).


Represents values for one shader's uniforms and textures, stored as `IGraphics.draw` accepts them.

Each uniform block is stored as its bytes at its declared size, by slot; each texture slot as a texture handle and its sampling. A draw passes the three arrays as they are:

```haxe
graphics.draw(pipeline.handle, [vertices], null, indices, 0, 6, 0, 1, values.textures, values.samplings, values.uniforms);
```

`IGraphics.draw` reads them during the call, so a value changed between two draws reaches each draw as it was then. Values are written by handle (`ShaderUniformValues`' `write` methods, `writeTexture`).

**Layers.** A values created over a base reads, for each uniform and texture it hasn't written and each block and texture it hasn't shared, the base's as they are now. A block it hasn't written into is the base's own bytes, shared by reference, so the block isn't copied. Its first write into one of the base's blocks creates its own copy of that block (copy on write), which receives the base's later changes to the block's other uniforms at its next read, once a change, never per draw. A base may itself have a base.

The layers an application creates: a scene's defaults; each material over them, its values written once; and a draw's own values over the material, its per-draw uniforms (a model's matrix, its bones) written each draw. A material-wide write then never reaches what a draw wrote, and a renderer maintains one draw values per shader, its `base` set to each draw's material, so the renderer doesn't allocate anything per draw:

```haxe
var defaults = new ShaderValues(lit);
var red = new ShaderValues(lit, defaults);              // a material
var drawn = new ShaderValues(lit);                      // the renderer's, for every draw through `lit`
// a draw:
drawn.base = red;
drawn.scene = mainScene;
drawn.writeMatrix(model, transform);
graphics.draw(pipeline.handle, buffers, null, indices, 0, count, 0, 1, drawn.textures, drawn.samplings, drawn.uniforms);
```

Setting `base` doesn't copy anything for the blocks the draw values haven't written into; the block containing their per-draw uniforms is populated again from the new base once (one copy of that block a draw). Without a base, a uniform reads 0, and a sampler doesn't read a texture.

**When values are read.** `IGraphics.draw` reads the arrays during the call, so a value written after a draw doesn't reach it. A batcher recording draws to submit later captures each (`capture`, into a reused `ShaderSnapshot`).

**Shared blocks and textures.** A block the shader names shared (`ShaderOptions.shared`) is read from a `ShaderBlockValues` shared on these values, their base, or their scene (`ShaderScene`), its bytes shared, never copied; a `ShaderSharedTexture` likewise for a sampler. Reading `uniforms` while a shared block isn't shared anywhere throws, naming the block, so a frame's data is never silently 0. Writing a shared block's uniform on these values throws too: it is written on the block.

**After a replacement** of the shader (`Shader.reloadCount`), the values are packed again into the new layout from what was written on them, at the next write or read; what the new shader lacks is retained, and written again if a later replacement restores it.

For a material whose values serve every variant of a set, `ShaderVariantValues` creates and retains one of these for each variant.

```haxe
function new(shader:Shader, ?base:ShaderValues, ?scene:ShaderScene)
final shader:Shader
var base(default, set):Null<ShaderValues>
var scene(get, set):Null<ShaderScene>
var uniforms(get, never):Array<Null<haxe.io.Bytes>>
var textures(get, never):Array<Int>
var samplings(get, never):Array<Sampling>
function writeTexture(sampler:ShaderSampler, texture:Int, ?sampling:Sampling):Void
function writeSamplerValue(sampler:ShaderSampler, value:ShaderValue):Void
function shareTexture(sampler:ShaderSampler, shared:ShaderSharedTexture):Void
function unshareTexture(sampler:ShaderSampler):Void
function shareBlock(block:ShaderBlockValues):Void
function unshareBlock(blockName:String):Void
function findSharedBlock(blockName:String):Null<ShaderBlockValues>
function capture(snapshot:ShaderSnapshot):Void
function deleteValue(uniform:ShaderUniform):Void
function deleteValues():Void
```

- `new`: Creates values for a shader.
  - `shader`: The shader.
  - `base`: Optional. Values of the same shader to read what these don't write or share from: a material's, under a draw's own.
  - `scene`: Optional. The scene to read shared blocks and textures from.
  - throws `String`: A base of another shader.
- `shader`: Gets the shader whose values these are.
- `base`: Gets or sets the values these read what they haven't written or shared from, or null: values of the same shader, as a material under a draw's own values. Setting it doesn't copy anything for a block these haven't written into; a block they have written into is populated again, once, from the new base's for what they didn't write.
  - throws `String`: Values of another shader.
- `scene`: Gets or sets the scene these read shared blocks and textures from when they don't share them and their base doesn't either, or null for their base's. Changing it doesn't copy anything.
- `uniforms`: Gets each uniform block's bytes, by slot (by stage and slot, proposal 10), at its declared size, or null for a slot the shader lacks: `IGraphics.draw`'s `uniforms`. The array is retained and updated in place: reading it doesn't allocate anything. A shared block's slot contains its `ShaderBlockValues.bytes`. Reading it throws while a block the shader names shared isn't shared anywhere.
- `textures`: Gets the texture handle bound at each texture slot, by slot, 0 where a texture isn't bound: `IGraphics.draw`'s `textures`, retained and updated in place.
- `samplings`: Gets how each texture slot is sampled, by slot: `IGraphics.draw`'s `samplings`, retained and updated in place.
- `writeTexture`: Writes the texture a sampler reads, and how.
  - `sampler`: The sampler.
  - `texture`: The texture, as an `IGraphics` handle of the sampler's kind, or 0 when the sampler doesn't read a texture.
  - `sampling`: Optional. How it is sampled; defaults to `Sampling.LINEAR`.
- `writeSamplerValue`: Writes a sampler from a value stored as data (`ShaderValue.Texture`).
  - `sampler`: The sampler.
  - `value`: A `ShaderValue.Texture`.
  - throws `String`: A value of another case.
- `shareTexture`: Sets a sampler to read a shared texture, until `unshareTexture`.
  - `sampler`: The sampler.
  - `shared`: The shared texture.
- `unshareTexture`: Stops a sampler reading a shared texture; it reads what was written, or its base's.
  - `sampler`: The sampler.
- `shareBlock`: Sets the shader's block of a shared block's name to read the shared block's bytes, replacing one of that name shared before.
  - `block`: The shared block.
  - throws `String`: A shader that doesn't name a shared block of that name.
- `unshareBlock`: Stops sharing a block of a name: it then reads its base's, or doesn't read anything.
  - `blockName`: The block's name.
- `findSharedBlock`: Returns the shared block a block of a name reads now: its own, or its base's.
  - `blockName`: The block's name.
  - returns: The shared block, or null.
- `capture`: Copies the values as a draw would read them now into a snapshot, for a draw recorded and submitted later.
  - `snapshot`: The snapshot, its bytes and arrays reused.
- `deleteValue`: Removes a uniform's written value, so it reads its base's again (or 0).
  - `uniform`: The uniform.
- `deleteValues`: Removes every written value, texture and share, so everything reads its base's again (or doesn't read anything).
