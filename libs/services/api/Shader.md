# Shader

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/Shader.hx`](../src/helix/services/shaders/Shader.hx), `import helix.services.shaders.Shader;`, implements `IShaderHandles`
Types of other libraries it names: [`import helix.platform.ShaderSource;`](../../platform/api/ShaderSource.md), [`import helix.platform.VertexBuffer;`](../../platform/api/VertexBuffer.md).


Represents a compiled shader: the program `IGraphics.createShader` builds, and what it declares, located by name.

A shader is compiled while the application builds, never while it executes: `compile` from GLSL files, `compileText` from GLSL text known then, `ShaderVariants.compile` for a set of variants, `makeExpr` for a library's macro. With `ShaderOptions.file`, `Shaders.watch` replaces it in place each time its file changes, so one shader, never null, serves a release build and a development build alike. It doesn't contain any GPU resource or any values: `ShaderPrograms` builds it on the GPU, and `ShaderValues` store what it reads, the defaults included, as values the application creates (`ShaderValues.base`).

**Stages.** Both stages are written in one of two forms, distinguished by the `#version` line:

- **`#version 450`**, Vulkan-style: attributes may declare `layout(location = n)`, blocks and textures `layout(binding = n)`.
- **`#version 300 es`, or 330 to 440,** as WebGL2 and GL write it: the stages don't declare a location or a binding, as GLSL ES 3.0 can't, and the compiler places everything; a `binding` or `location` written in this form is refused. GLSL ES 100's `attribute`, `varying`, `gl_FragColor` and `texture2D` are not accepted.

**Loose uniforms** (`uniform vec4 tint;`, outside a block) are accepted in either form, so a variant's own uniforms, declared under its `#ifdef`, don't require a block of their own. Both stages' are gathered into one block, `helix_uniforms`, read by both (platform proposal 6): the vertex stage's in the order it declares them (an include's where it is included), then the fragment stage's not already there. A uniform both stages declare loose is one member; declared with two types, it is refused. A program without loose uniforms doesn't have that block. Every block is laid out by std140, whether or not it declares `layout(std140)`.

**Types.** Blocks contain `float`, `vecN`, `matN`, `int`, `ivecN`, `uint`, `uvecN`, `bool` and `bvecN` members together, structs, and arrays of any of them. Each struct field is a uniform located by its path (`material.roughness`); a field of an array of structs is one uniform whose elements are the array's (`lights.color`). An array inside an array of structs, a `double`, and a sampler array (`sampler2D maps[4]`) are refused, naming them.

**Placement**, where the GLSL doesn't declare it. Blocks and textures are numbered apart: blocks 0 to 3 in each stage (platform proposal 10, as SDL_GPU binds four a stage; a block both stages read uses a slot in each), textures 0 to 11, as every adapter binds them; one past them is refused. Named blocks without a binding receive the lowest free block bindings in the order declared, then `helix_uniforms`, then the shared blocks gathered from loose uniforms (`ShaderSharedBlock.uniforms`). Textures without a binding receive the lowest free texture bindings, in the order declared. Attributes without a location receive the lowest free locations in the order declared, a matrix a location a column. A block both stages declare alike is one block at one binding, read by both. Since everything is located by name, and a pipeline names the uniform it flips by its place (`ShaderPipelineState.flipUniform`, platform proposal 9), rules of placement aren't the application's to maintain: `findUniformPlace` reports where a uniform is, and a library with a rule of its own passes a `check`.

**Includes and defines.** A quoted `#include` resolves beside the including file, then in `ShaderOptions.includeDirectories`; one in angle brackets in the texts `ShaderOptions.includes` names, then in each of the build's class paths (`#include <helix/draw/color.glsl>`). The stages don't declare the include extension: the compiler enables it. Defines are passed to the compiler, so a line in an error is the file's; each stage also has `HELIX_VERTEX` or `HELIX_FRAGMENT`.

**Macros and the application's own types.** The service's types that contain macros don't import anything with a build macro, so they type in the macro context. An application's own class containing a macro, or calling one at its class level, that also names a platform enum built by a macro (`Sampling`'s `Filter`) places that use under `#if !macro`, or places the macro in a class of its own, as `ShaderValueClasses` is.

**Strict, where GL is lenient.** A write of the wrong kind throws, where GL ignores a `glUniform` of the wrong type; a layer matching GL (helix-raylib's `SetShaderValue`) checks the handle's `type` itself and skips.

**With hotreload-hx's code reload**, statics retain their values, so a `static final` containing a compiled shader retains the old one when its text constant changes and the code reloads: an edit reaches a running page through the shader's `file` and `Shaders.watch`, not through the code reload.

A uniform's initializer in the GLSL (`uniform float roughness = 0.5;`) is refused, naming `ShaderValues.base`, as the compiler would discard it. Every declared uniform is reflected, read by the code or not (`ShaderUniform.active` indicates which). An error stops the build at the call, naming the file and line.

```haxe
var glow = Shader.compile("quad.vert", "glow.frag", {file: "shaders/glow.shader"});
var defaults = new ShaderValues(glow);
defaults.writeFloat(glow.getUniform("strength"), 1);
var values = new ShaderValues(glow, defaults);
values.writeColor(glow.getUniform("tint"), 0xffffc040);
values.writeTexture(glow.getSampler("image"), texture);
```

```haxe
function new(source:ShaderSource, ?filePath:String)
static macro function compile(vertex:String, fragment:String, ?options:ShaderOptions):Shader
static macro function compileText(vertex:String, fragment:String, ?options:ShaderOptions):Shader
var source(default, null):ShaderSource
var attributes(default, null):Array<ShaderAttribute>
var uniforms(get, never):Array<ShaderUniform>
var samplers(get, never):Array<ShaderSampler>
var reloadCount(default, null):Int
final reloadListeners:Array<Shader -> Void>
var reloadError(default, null):Null<String>
final filePath:Null<String>
function hasUniform(name:String):Bool
function hasSharedBlock(blockName:String):Bool
function reserveUniform(name:String):ShaderUniform
function reserveUniformPath(path:String):ShaderUniformPath
function reserveSampler(name:String):ShaderSampler
function hasSampler(name:String):Bool
function getUniform(name:String):ShaderUniform
function findUniform(name:String):Null<ShaderUniform>
function getUniformPath(path:String):ShaderUniformPath
function findUniformPath(path:String):Null<ShaderUniformPath>
function getSampler(name:String):ShaderSampler
function findSampler(name:String):Null<ShaderSampler>
function findUniformPlace(uniform:ShaderUniform):Null<{offset:Int, blockSlot:Int}>
function getAttribute(name:String):ShaderAttribute
function findAttribute(name:String):Null<ShaderAttribute>
function computeVertexBuffer(names:Array<String>, ?instanced:Bool = false):VertexBuffer
function computeUnfedAttributes(buffers:Array<VertexBuffer>):Array<ShaderAttribute>
function withNames(names:Map<String, String>):Shader
```

- `new`: Creates a shader from a compiled program, reading its reflection.
  - `source`: The program, with its blocks' members and its attributes' types.
  - `filePath`: Optional. The asset path of its file.

  The macros insert a call to it in the application, and `Shaders.load` creates one for each file it loads.
- `compile`: Compiles a vertex and a fragment stage while the application builds, and returns the shader as a value in the application.
  - `vertex`: The vertex stage's file, relative to the file containing the call.
  - `fragment`: The fragment stage's file, relative to the file containing the call.
  - `options`: Optional. Defines, includes, shared blocks, a check, and a file: a constant object, at the call or a class's static constant (`LitShader.OPTIONS`), so options many calls share live in one place.
  - returns: The shader.

  A browser build contains GLSL ES 300 alone; a native build GLSL 410 and SDL_GPU's dialects besides. Both stages are required: a layer whose users may omit one (raylib's `LoadShader(null, "x.fs")`) supplies its own default, through `makeExpr`.
- `compileText`: Compiles a vertex and a fragment stage from GLSL text known while the application builds, and returns the shader as a value in the application.
  - `vertex`: The vertex stage's GLSL.
  - `fragment`: The fragment stage's GLSL.
  - `options`: Optional. Defines, includes, shared blocks, a check, and a file.
  - returns: The shader.

  Each stage's text is a string literal, a static `String` constant of a class (`static inline final` or `static final` with a constant value), or such strings joined with `+`, so a class can store its GLSL where it is used (`StandardMaterial.VERTEX`). A quoted `#include` resolves beside the file declaring the text: the call's for a literal, the constant's class's for a constant.
- `source`: Gets the compiled program in every dialect the build's adapters accept, as `IGraphics.createShader` accepts it, with its reflection: its blocks' members (`ShaderBlock.members`) and its attributes' types.
- `attributes`: Gets the vertex attributes, by slot: entry i is the attribute at slot i, so a matrix, which uses a slot a column from its own, is the entry at each of its columns' slots, the same record each time.
- `uniforms`: Gets every uniform's handle, in block order.
- `samplers`: Gets every sampled texture's handle, in slot order.
- `reloadCount`: Gets the number of times a change of its file has replaced it in place (`Shaders.watch`): 0 until then.
  After a replacement, `source` and the reflection are the new file's, and every handle and values created for it follows on its own. What was built on the GPU from it is its holder's to build again (`ShaderPrograms` does). A shader `withNames` created from it is replaced with it. A replacement happens at `Shaders.prepareFrame`, never mid-frame. Code that acts on one adds a `reloadListeners` function rather than watching this count.
- `reloadListeners`: Gets the functions called after each replacement in place, once the reflection, every handle and every values created for it have followed, in the order added: an application adds and removes its own (`reloadListeners.push(f)`, `reloadListeners.remove(f)`). Each receives the shader. A rejected replacement (`reloadError`) doesn't call any.
- `reloadError`: Gets why the last replacement wasn't applied, or null when it was: a file that doesn't read or contains another kind of shader or other features (`Shaders`), or a replaced program the GPU refused (`ShaderPrograms`). The shader, and what was built from it, remain unchanged, and this property reports the reason where a holder can observe it as well as in the log.
- `filePath`: Gets the asset path of its file (`ShaderOptions.file`), which `Shaders.watch` watches, or null when it was compiled without one. It is set whatever the build, whether or not the build wrote the file.
- `hasUniform`: Returns whether the shader declares a uniform.
  - `name`: Its path, or the name `withNames` assigned it.
  - returns: True when it is declared.
- `hasSharedBlock`: Returns whether the shader shares a block (`ShaderOptions.shared`): names it shared and declares it.
  - `blockName`: The block's name.
  - returns: True when it does.
- `reserveUniform`: Returns a handle for a uniform the shader may declare now or only after a replacement, for code written ahead of the GLSL: one not declared now is `declared` false, retains what is written through it, and binds when a replacement declares it, its type then the declaration's. A value retained that the declared type doesn't accept is logged and discarded.
  - `name`: Its path, or the name `withNames` assigned it.
  - returns: The handle, the same each call; the declared one's when the shader declares it.
- `reserveUniformPath`: Returns a uniform and element for a path as GLSL writes it (`pointLights[1].color`) that the shader may declare only after a replacement, binding as `reserveUniform` does.
  - `path`: The path.
  - returns: The uniform and the element, the same object for the same path.
- `reserveSampler`: Returns a handle for a texture the shader may sample now or only after a replacement, binding, its kind then the declaration's, when a replacement declares it.
  - `name`: Its GLSL name, or the name `withNames` assigned it.
  - returns: The handle, the same each call.
- `hasSampler`: Returns whether the shader samples a texture.
  - `name`: Its GLSL name, or the name `withNames` assigned it.
  - returns: True when it is declared.
- `getUniform`: Returns the handle of a uniform the shader declares.
  - `name`: Its path (`roughness`, `material.roughness`, `lights.color`), or the name `withNames` assigned it.
  - returns: The handle, the same each call.
  - throws `String`: A name the shader doesn't declare, listing those it does; for `lights[0].position`, it names `lights.position` and `getUniformPath`.
- `findUniform`: Locates the handle of a uniform the shader may not declare.
  - `name`: Its path, or the name `withNames` assigned it.
  - returns: The handle, the same each call, or null.
- `getUniformPath`: Returns a uniform and element from a path as GLSL writes it, with brackets (`pointLights[1].color`, `bones[3]`), or without.
  - `path`: The path.
  - returns: The uniform and the element, the same object for the same path.
  - throws `String`: A path whose uniform the shader doesn't declare, or an index past its elements.
- `findUniformPath`: Locates a uniform and element from a path that may not be declared.
  - `path`: The path.
  - returns: The uniform and the element, or null: for a uniform the shader doesn't declare, an index past its elements, a path naming a struct or a struct's element rather than a field (`lights[1]`, `lights`), or a sampler's name.
- `getSampler`: Returns the handle of a texture the shader samples.
  - `name`: Its GLSL name, or the name `withNames` assigned it.
  - returns: The handle, the same each call.
  - throws `String`: A name the shader doesn't declare, listing those it does.
- `findSampler`: Locates the handle of a texture the shader may not sample.
  - `name`: Its GLSL name, or the name `withNames` assigned it.
  - returns: The handle, or null.
- `findUniformPlace`: Returns where a uniform is in this shader: its block's slot and its byte offset, as a pipeline's flip (proposal 9) or a check reads them.
  - `uniform`: The uniform.
  - returns: The slot and offset, the first block's when two stages' blocks contain it, or null when this shader doesn't declare it.
- `getAttribute`: Returns a vertex attribute the shader reads.
  - `name`: Its GLSL name, or the name `withNames` assigned it.
  - returns: The attribute, with its slot and type.
  - throws `String`: A name the shader doesn't declare, listing those it does.
- `findAttribute`: Locates a vertex attribute the shader may not read.
  - `name`: Its GLSL name, or the name `withNames` assigned it.
  - returns: The attribute, or null.
- `computeVertexBuffer`: Returns the layout of a vertex buffer built for this shader, its records containing the attributes named, packed as floats in the order provided.
  - `names`: The attributes, in their order in a record, by GLSL name or the name `withNames` assigned them.
  - `instanced`: Optional. Whether the buffer steps once an instance; defaults to false.
  - returns: The buffer's layout: its stride, the sum of the attributes' sizes, and an attribute a column.
  - throws `String`: A name the shader doesn't declare, or an integer attribute (`ivec4`), which the platform can't feed yet.

  It suits a buffer an application populates for this shader (a sprite batch's, a variant's own). A mesh whose records are laid out already, drawn by any shader, is a `ShaderVertexLayout` (`ShaderVertexLayout.fromAttributes` packs one the same way for any shader). Each attribute contains its type's floats (`ShaderValueType.componentCount` times `columnCount`), and a matrix a `VertexAttribute` a column at consecutive slots, as `PipelineDesc.buffers` accepts them.

  ```haxe
  var layout = shader.computeVertexBuffer(["position", "normal", "texCoord"]);   // 32-byte records
  var instances = shader.computeVertexBuffer(["instanceTransform"], true);       // 64-byte records, a slot a column
  ```
- `computeUnfedAttributes`: Returns the attributes the shader reads that aren't fed by any buffer of a layout, for a check before a pipeline is created.
  - `buffers`: The layout, as `PipelineDesc.buffers` contains it.
  - returns: The attributes not fed by any buffer, empty when every one is fed.

  Such an attribute reads its layout's constant (`ShaderVertexLayout.constants`), or (0, 0, 0, 1) (platform proposal 8).
- `withNames`: Returns this shader with some of its names changed, for code that locates what a shader declares by names other than its GLSL's.
  - `names`: Each GLSL name, mapped to the name it is to be located by.
  - returns: The shader with the names changed.
  - throws `String`: Two names mapped to one, or a new name that another attribute, uniform or texture of the same kind already has.

  The program is the same: only the names its `find...`, `get...` and `has...` methods accept change. A renamed thing is located by its new name alone; a struct's name renames the paths that start with it (`light` the `light.color`); a name in the map that the shader doesn't declare is skipped, so one map serves shaders that declare different parts of it. The shader returned is replaced with it; this one is unchanged.

  ```haxe
  // raylib's names, as helix-draw populates them
  var lit = Shader.compile("lit.vs", "lit.fs").withNames([
  	"vertexPosition" => "position", "vertexTexCoord" => "texCoord", "vertexColor" => "color",
  	"mvp" => "modelViewProjection", "colDiffuse" => "baseColor", "texture0" => "baseColorTexture"
  ]);
  ```
