# ShaderSource

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/ShaderSource.hx`](../src/helix/platform/ShaderSource.hx), `import helix.platform.ShaderSource;`

Represents a compiled program, with its stages in each dialect the adapters compile, its vertex attributes, and what it binds.

`IGraphics.createShader` builds a program from it. An adapter reads only its own dialect. That is GLSL ES 300 in the browser, GLSL 410 for GL natively, and SDL_GPU's stages for SDL_GPU. The attributes with their types, the blocks with their members, and the textures are the program's reflection, for a caller that populates them by name.

- `vertexOutputs:Array<ShaderVarying>`: The values the vertex stage passes on, by location: what it declares as outputs.
- `uniformBlocks:Array<ShaderBlock>`: The uniform blocks it declares, with their members.
- `textures:Array<ShaderTexture>`: The textures it samples.
- `sdlGpu:Null<SdlGpuStages>`: SDL_GPU's stages. Present only in a build for SDL_GPU.
- `points:Null<Bool>`: Whether the vertex stage writes a point size of 1, compiled with `ShaderCompileOptions.points`, so `Primitive.Points` pipelines may draw it. Optional; false when omitted.
- `glsl410:Null<ShaderStages>`: GLSL 410, for GL natively. Absent from a browser build.
- `glsl300es:ShaderStages`: GLSL ES 300, for WebGL2.
- `fragmentInputs:Array<ShaderVarying>`: The values the fragment stage receives, by location: what it declares as inputs.
- `attributes:Array<String>`: The vertex attributes' names, by slot. A matrix's name is at its first slot, and its other columns' slots contain "".
- `attributeTypes:Array<String>`: The vertex attributes' GLSL types (`float`, `vec2`, `vec3`, `vec4`, `mat4`, `int`, `ivec4` and the rest), by slot: a matrix's at its first slot, and its columns' (`vec4` for a `mat4`) at the rest.
- `activeAttributes:Array<Int>`: The slots of the vertex attributes the vertex stage's code reads, as glslang determines; the others are declared and fed, and unread. A matrix's slot is its first column's.
