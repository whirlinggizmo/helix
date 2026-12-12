# ShaderPipeline

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderPipeline.hx`](../src/helix/services/shaders/ShaderPipeline.hx), `import helix.services.shaders.ShaderPipeline;`

Represents a pipeline `ShaderPrograms` retains for a shader, a state and a vertex layout: an object a renderer stores, whose `handle` stays current across the shader's replacements.

It is never built inside a pass. After its shader is replaced, `handle` retains the old pipeline, which draws as before, until the next `ShaderPrograms.prepareFrame`, the frame's start, disposes the old program and its pipelines and builds the new; `buildCount` then moves. A replaced program the GPU refuses is never a throw: the old program and pipeline stay, and `buildError` and the shader's `reloadError` state why.

```haxe
final shader:Shader
final state:ShaderPipelineState
final layout:ShaderVertexLayout
var handle(get, never):Int
var buildCount(default, null):Int
var buildError(default, null):Null<String>
```

- `shader`: Gets the shader.
- `state`: Gets the state.
- `layout`: Gets the vertex layout.
- `handle`: Gets the pipeline's `IGraphics` handle: the one built last, the old one until the frame after a replacement.
- `buildCount`: Gets the number of times it has been built: a renderer comparing it with the count it read determines that the handle changed.
- `buildError`: Gets why the last build failed (a replaced program the GPU refused, with its log), the old pipeline retained, or null.
