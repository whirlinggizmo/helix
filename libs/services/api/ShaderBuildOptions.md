# ShaderBuildOptions

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/shaders/ShaderBuildOptions.hx`](../src/helix/services/shaders/ShaderBuildOptions.hx), `import helix.services.shaders.ShaderBuildOptions;`

Represents how `Shader.makeExpr` and `ShaderVariants.makeExpr` compile, for a library's macro: `ShaderOptions`' choices as values the macro has produced rather than constants at a call.

- `shared:Null<Array<ShaderSharedBlock>>`: The blocks whose values are shared, as `ShaderOptions.shared`. Optional; empty by default.
- `points:Null<Bool>`: Whether the compiler wraps the vertex stage to write a point size of 1, as `ShaderOptions.points`. Optional; false by default.
- `includes:Null<Map<String, String>>`: Texts an angle-bracket `#include` includes by name, before the build's class paths are looked in. Optional; empty by default.
- `includeDirectories:Null<Array<String>>`: Directories a quoted `#include` looks in after the including file's own. Optional; empty by default.
- `file:Null<String>`: The asset path of the file, as `ShaderOptions.file`. Optional; not set by default.
- `everyTarget:Null<Bool>`: Whether the program is compiled for every target, whatever the build's: GLSL ES, GLSL 410 and SDL_GPU's stages, for a file one page and one native application both load. Optional; false by default, the build's target's alone.
- `defines:Null<Array<String>>`: Names defined in both stages, each `NAME` (defined as 1) or `NAME=VALUE`, besides each stage's `HELIX_VERTEX` or `HELIX_FRAGMENT`. Optional; empty by default.
- `clipScale:Null<Bool>`: Whether the compiler wraps the vertex stage with a clip scale, as `ShaderOptions.clipScale`. Optional; false by default.
- `check:Null<Shader -> Null<String>>`: The library's rules, executed on the compiled shader: returns why it breaks them, which stops the build, or null. Optional.
