# ShaderCompileOptions

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/tools/ShaderCompileOptions.hx`](../src/helix/platform/tools/ShaderCompileOptions.hx), `import helix.platform.tools.ShaderCompileOptions;`

Represents how `ShaderCompiler.compileText` compiles: the dialects it produces besides GLSL ES 300 (WebGL2), which every `ShaderSource` contains, where includes are looked for, the names defined, whether loose uniforms are accepted, and how the vertex stage is wrapped.

- `sdlGpu:Bool`: Whether to produce SDL_GPU's stages: SPIR-V, MSL and HLSL.
- `points:Null<Bool>`: Whether to wrap the vertex stage so it writes a point size of 1, `gl_PointSize = 1.0` after its own `main`, for `Primitive.Points` pipelines. Optional; false by default.
- `looseUniforms:Null<Bool>`: Whether a stage may declare uniforms outside a block (`uniform vec3 diffuse;`), in either form of source. Optional; false by default.
- `includeDirectories:Null<Array<String>>`: Directories `#include` looks in, after the directory of each stage's file. Optional; empty by default.
- `glsl410:Bool`: Whether to produce GLSL 410, for GL natively.
- `gatheredBlocks:Null<Array<{uniforms:Array<String>, name:String}>>`: Loose uniforms gathered by name into blocks of their own, which both stages read, each laid out in the order its names are listed, placed after `helix_uniforms`. Optional; empty by default. A name that isn't declared in either stage is refused.
- `defines:Null<Array<String>>`: Names defined in both stages, each `NAME` (defined as 1) or `NAME=VALUE`, as glslang's `-D` accepts them. Optional; empty by default.
- `clipScale:Null<Bool>`: Whether to wrap the vertex stage with a clip scale it multiplies `gl_Position` by, a loose `vec4 helix_clipScale`, for `ClipFlip.ClipScale`. Optional; false by default.
