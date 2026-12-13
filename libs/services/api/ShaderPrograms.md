# ShaderPrograms

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderPrograms.hx`](../src/helix/services/shaders/ShaderPrograms.hx), `import helix.services.shaders.ShaderPrograms;`
Types of other libraries it names: [`import helix.platform.IGraphics;`](../../platform/api/IGraphics.md).


Provides shaders built on the GPU: a program for each shader, a pipeline for each state and vertex layout it is drawn with, each built again when the shader is replaced in place.

`getPipeline` returns a `ShaderPipeline`, the same object for the same shader, state and layout (the state distinguished by its values, the layout by its values too, so a layout created again with the same buffers, placements and constants locates the same pipeline), which a renderer stores and draws through by its `handle`. The layout is resolved for each shader by name or slot (`ShaderVertexLayout.computeBuffers`), with an attribute that isn't fed by any buffer read as its constant; the state's `flipUniform` is located in each shader (`Shader.findUniformPlace`). Both are performed once, and again after a replacement; a draw doesn't create anything.

**A pass doesn't build anything**, and that is enforced. A frame extends from `prepareFrame`, which the application, or the renderer it draws through, calls before the frame's first pass (before `IGraphics.beginTargetPass`, `beginShadowPass` or `beginFrame`), to `finishFrame`, after its last. `prepareFrame` rebuilds what is stale after a shader is replaced; until it does, draws use the old pipeline. Between the two, a `getPipeline`, `getProgram` or `prepare` that would build throws, naming the pipeline, while `findPipeline` and a `getPipeline` of one already built never build. First builds happen at setup, or while a level loads, through `prepare` and `prepareVariants`.

```haxe
var programs = new ShaderPrograms(graphics);
programs.prepareVariants(lit, [
	{features: ShaderFeatures.NONE, state: ShaderPipelineState.OPAQUE, layout: mesh},
	{features: skinned, state: ShaderPipelineState.OPAQUE, layout: skinnedMesh},
	{features: ShaderFeatures.NONE, state: shadowCaster, layout: mesh}
]);
var pipeline = programs.getPipeline(lit.getShader(skinned), ShaderPipelineState.OPAQUE, skinnedMesh);   // retained by the renderer
// each frame:
programs.prepareFrame();
graphics.beginFrame(width, height, 0xff000000);
graphics.draw(pipeline.handle, buffers, null, indices, 0, count, 0, 1, values.textures, values.samplings, values.uniforms);
graphics.endFrame();
programs.finishFrame();
```

```haxe
function new(graphics:IGraphics)
function prepareFrame():Void
function finishFrame():Void
function getProgram(shader:Shader):Int
function getPipeline(shader:Shader, state:ShaderPipelineState, layout:ShaderVertexLayout):ShaderPipeline
function findPipeline(shader:Shader, state:ShaderPipelineState, layout:ShaderVertexLayout):Null<ShaderPipeline>
function prepare(shader:Shader, state:ShaderPipelineState, layout:ShaderVertexLayout):Void
function prepareVariants(variants:ShaderVariants, pipelines:Array<{state:ShaderPipelineState, layout:ShaderVertexLayout, features:ShaderFeatures}>):Array<ShaderPipeline>
function disposeShader(shader:Shader):Void
function dispose():Void
```

- `new`: Creates the programs over the graphics they are built on.
  - `graphics`: The graphics.
- `prepareFrame`: Starts a frame, before its first pass: rebuilds every program and pipeline whose shader was replaced since, then refuses builds until `finishFrame`. A rebuild the GPU refuses retains the old (`ShaderPipeline.buildError`, `Shader.reloadError`).
- `finishFrame`: Ends a frame, after its last pass: builds are allowed again.
- `getProgram`: Returns a shader's program, built the first time and again at the `prepareFrame` after each replacement.
  - `shader`: The shader.
  - returns: The program's `IGraphics` handle.
  - throws `String`: A first build inside a frame (between `prepareFrame` and `finishFrame`), or a first program the GPU doesn't build, with its log.
- `getPipeline`: Returns the pipeline drawing a shader with a state and a vertex layout, built the first time.
  - `shader`: The shader.
  - `state`: What the pipeline fixes besides its program and layout.
  - `layout`: The mesh's vertex layout.
  - returns: The pipeline, the same object for the same shader, state and layout.
  - throws `String`: A first build inside a frame; a layout the shader can't read (`ShaderVertexLayout.computeBuffers`); a state whose `flip` isn't `None` for a shader without its `flipUniform`; or a first build the GPU refuses.
- `findPipeline`: Locates a pipeline already built, never building one, as a draw inside a pass may request.
  - `shader`: The shader.
  - `state`: The state.
  - `layout`: The vertex layout.
  - returns: The pipeline, or null when one wasn't built for them.
- `prepare`: Builds a shader's program and a pipeline ahead of its draws, outside a frame.
  - `shader`: The shader.
  - `state`: The state.
  - `layout`: The vertex layout.
  - throws `String`: A call inside a frame, or what `getPipeline` throws.
- `prepareVariants`: Builds the pipelines some variants are drawn with, each variant with the state and layout it pairs with, outside a frame.
  - `variants`: The set.
  - `pipelines`: Each pipeline to build: a variant's features, a state and a layout. A variant may appear several times.
  - returns: The pipelines, by the same index.
  - throws `String`: A call inside a frame, a combination not compiled, or what `getPipeline` throws.
- `disposeShader`: Disposes a shader's program and its pipelines, as when it isn't drawn any longer. Inside a frame it is deferred to `finishFrame`, so draws already performed continue working. Its retained `ShaderPipeline`s then have `handle` 0, and are built again, the same objects, by the next `getPipeline` or `prepare` for them outside a frame.
  - `shader`: The shader.
- `dispose`: Disposes every program and pipeline it built.
