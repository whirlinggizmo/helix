# ShaderOptions

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/shaders/ShaderOptions.hx`](../src/helix/services/shaders/ShaderOptions.hx), `import helix.services.shaders.ShaderOptions;`

Represents how a build-time compile at a call compiles: every macro that compiles a shader accepts it, as a constant object written at the call or a class's static constant containing one (`static final OPTIONS:ShaderOptions = {...}`), so options several calls share live in one place. An array of them composes, left to right: `[Lit.OPTIONS, {file: "shaders/lit.shader"}]` uses `Lit.OPTIONS` and sets `file`; a later array (`defines`, `shared`) is added to an earlier one, a later value replaces an earlier one.

```haxe
Shader.compile("lit.vert", "lit.frag", {defines: ["MAX_LIGHTS=8"], includes: "three.ShaderChunk", shared: [{name: "Frame"}],
	file: "shaders/lit.shader"});
```

- `shared:Null<Array<ShaderSharedBlock>>`: The blocks whose values are shared (`ShaderBlockValues`): a block the shader declares, or loose uniforms gathered into one. Optional; empty by default. A values drawn while a shared block isn't shared on it or on its base throws, so a frame's data is never silently 0, and a typed values class omits a shared block's members (`ShaderValueClasses.buildBlock` generates the block's own).
- `points:Null<Bool>`: Whether the compiler wraps the vertex stage so it writes a point size of 1 after the stage's own `main`, whatever the stage wrote, so a pipeline may draw it as points (`ShaderPipelineState.primitive` `Points`, which the platform refuses over any other shader). Optional; false by default.
- `includes:Null<String>`: A class whose static `String` constants (`static inline final` or `static final` with a constant value) are texts an angle-bracket `#include` includes by the constant's name: `#include <common>` includes `common`. It is named as Haxe names it from the call's file: `ShaderChunk`, `three.ShaderChunk`, or `three.Chunks.Standard` for a type in another type's module. Optional; not set by default. An included text may include others. They are looked in before the build's class paths.
- `includeDirectories:Null<Array<String>>`: Directories a quoted `#include` looks in after the including file's own, relative to the file containing the call. Optional; empty by default.
- `file:Null<String>`: The asset path of a file containing the compiled shader (`shaders/lit.shader`), which `Shaders.watch` watches, so the shader is replaced in place when the file changes. Optional; not set by default.
- `defines:Null<Array<String>>`: Names defined in both stages, each `NAME` (defined as 1) or `NAME=VALUE`. Optional; empty by default. Each stage also has its own: `HELIX_VERTEX` in the vertex stage, `HELIX_FRAGMENT` in the fragment stage, so a file both include distinguishes them.
- `clipScale:Null<Bool>`: Whether the compiler wraps the vertex stage so a draw into a render target is turned the right way up whatever the shader writes: it declares a loose `vec4 helix_clipScale` and multiplies `gl_Position` by it, component by component, after the stage's own `main`. Optional; false by default. A pipeline flips it with `flip: ClipScale, flipUniform: "helix_clipScale"` (`ShaderPipelineState.CLIP_SCALE`): a layer whose users write their own vertex stages (helix-raylib) doesn't require a named matrix.
- `check:Null<String>`: A static function `Shader->Null<String>`, by its dotted path (`helix.draw.ShaderRules.check`), executed on the compiled shader while the application builds: it returns why the shader breaks a library's rules, which stops the build at the call, or null. Optional; the shader isn't checked by default.
