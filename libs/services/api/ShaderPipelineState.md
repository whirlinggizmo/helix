# ShaderPipelineState

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderPipelineState.hx`](../src/helix/services/shaders/ShaderPipelineState.hx), `import helix.services.shaders.ShaderPipelineState;`
Types of other libraries it names: [`import helix.platform.Blend;`](../../platform/api/Blend.md), [`import helix.platform.ClipFlip;`](../../platform/api/ClipFlip.md), [`import helix.platform.ColorChannels;`](../../platform/api/ColorChannels.md), [`import helix.platform.CullFace;`](../../platform/api/CullFace.md), [`import helix.platform.DepthTest;`](../../platform/api/DepthTest.md), [`import helix.platform.Primitive;`](../../platform/api/Primitive.md).


Represents what a pipeline fixes besides its program and its vertex layout: a `PipelineDesc` without `shader` and `buffers`, and the uniform flipped for a render target by name, for `ShaderPrograms`, which retains one pipeline for each state by its values.

```haxe
var shadowCaster = ShaderPipelineState.OPAQUE.with({depthOnly: true, cull: Front});
```

```haxe
function new(?values:{primitive:Null<Primitive>, indexed:Null<Bool>, flipUniform:Null<String>, flip:Null<ClipFlip>, depthWrite:Null<Bool>, depthTest:Null<DepthTest>, depthOnly:Null<Bool>, cull:Null<CullFace>, colorWrite:Null<ColorChannels>, clockwise:Null<Bool>, blend:Null<Blend>})
static final OPAQUE(default, null):ShaderPipelineState
static final ALPHA(default, null):ShaderPipelineState
static final ADDITIVE(default, null):ShaderPipelineState
static final SPRITES(default, null):ShaderPipelineState
static final CLIP_SCALE(default, null):ShaderPipelineState
final primitive:Primitive
final indexed:Bool
final blend:Blend
final depthTest:DepthTest
final depthWrite:Bool
final cull:CullFace
final clockwise:Bool
final depthOnly:Bool
final colorWrite:ColorChannels
final flip:ClipFlip
final flipUniform:String
function with(values:{primitive:Null<Primitive>, indexed:Null<Bool>, flipUniform:Null<String>, flip:Null<ClipFlip>, depthWrite:Null<Bool>, depthTest:Null<DepthTest>, depthOnly:Null<Bool>, cull:Null<CullFace>, colorWrite:Null<ColorChannels>, clockwise:Null<Bool>, blend:Null<Blend>}):ShaderPipelineState
```

- `new`: Creates a state, each value provided or as `OPAQUE` has it.
  - `values`: Optional. The values that differ from `OPAQUE`'s.
- `OPAQUE`: Opaque triangles, indexed, depth tested and written, back faces culled, the uniform `viewProjection` flipped for a render target: the name a library's shaders use. A layer whose shaders name it otherwise provides its own (raylib's `mvp`: `OPAQUE.with({flipUniform: "mvp"})`).
- `ALPHA`: As `OPAQUE`, blended by alpha, depth not written.
- `ADDITIVE`: As `ALPHA`, adding light.
- `SPRITES`: 2D: blended by alpha, without depth, faces not culled, `projection` flipped.
- `CLIP_SCALE`: As `OPAQUE`, flipping the clip scale a shader compiled with `ShaderOptions.clipScale` declares, whatever else it reads.
- `primitive`: Gets the primitive the draws produce.
- `indexed`: Gets whether the draws are indexed, by uint32 indices.
- `blend`: Gets how the colors are combined with the target's.
- `depthTest`: Gets the depth test.
- `depthWrite`: Gets whether the draws write depth.
- `cull`: Gets which faces are culled.
- `clockwise`: Gets whether clockwise winding is the front face.
- `depthOnly`: Gets whether the draws write depth alone, for a shadow pass.
- `colorWrite`: Gets the color channels the draws write.
- `flip`: Gets how a draw into a render target is turned the right way up: `ViewProjection` a matrix's y row, `ClipScale` a vec4 clip scale the shader multiplies `gl_Position` by, `None` without a flip.
  A shader is flipped only through a uniform it reads, one of those two; `ShaderOptions.clipScale` adds one to any shader (`CLIP_SCALE`). A flipped draw's winding is reversed with it, by the adapter, so `clockwise` and `cull` retain their meaning in a target and on the screen alike. A shadow pass is never flipped: a shadow map is stored bottom first, as clip space maps to it (`IGraphics.createShadowMap`).
- `flipUniform`: Gets the uniform `flip` reads, by name. `ShaderPrograms` locates its place in each shader (`Shader.findUniformPlace`), again after a replacement, and the pipeline names that place (platform proposal 9); `ShaderPrograms.getPipeline` refuses a shader without it unless `flip` is `None`.
- `with`: Returns this state with some values changed; this one is unchanged.
  - `values`: The values that differ.
  - returns: The new state.
