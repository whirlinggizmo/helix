# ShaderBlockCompiler

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/tools/ShaderBlockCompiler.hx`](../src/helix/services/tools/ShaderBlockCompiler.hx), `import helix.services.tools.ShaderBlockCompiler;`

Provides build-time macros creating a shared block's values from its declaration alone, so a shader that shares the block isn't required to create them (a renderer's camera before any material is loaded). They reside here, apart from `ShaderBlockValues`, so typing them never types the values classes in the macro context (`Shader`'s note on macros).

```haxe
static macro function compile(file:String, blockName:String, ?uniforms:Array<String>):ShaderBlockValues
static macro function compileText(text:String, blockName:String, ?uniforms:Array<String>):ShaderBlockValues
```

- `compile`: Creates values for a shared block from its declaration alone, a file the shaders that share it include, compiled while the application builds, so a shader that shares the block isn't required to create them (a renderer's camera before any material is loaded).
  - `file`: The GLSL file declaring the block (a named `uniform` block, or the loose uniforms `uniforms` names), relative to the file containing the call.
  - `blockName`: The block's name.
  - `uniforms`: Optional. Loose uniforms in the file gathered into the block, as `ShaderSharedBlock.uniforms`.
  - returns: New values for the block, every member 0: each evaluation creates a new one.

  ```haxe
  var camera = ShaderBlockCompiler.compile("camera.glsl", "Camera");
  ```
- `compileText`: Creates values for a shared block from its declaration as GLSL text known while the application builds, as `Shader.compileText` accepts text (a literal, or a class's string constant), so a library storing its GLSL in constants doesn't require a file.
  - `text`: The GLSL declaring the block.
  - `blockName`: The block's name.
  - `uniforms`: Optional. Loose uniforms in the text gathered into the block.
  - returns: New values for the block, every member 0.
