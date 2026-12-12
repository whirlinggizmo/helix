# ShaderVariants

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderVariants.hx`](../src/helix/services/shaders/ShaderVariants.hx), `import helix.services.shaders.ShaderVariants;`, implements `IShaderHandles`

Represents one shader compiled once for each combination of features while the application builds, and located by its features.

A feature is a define a variant has on or off (`USE_MAP`, `SKINNED`): a name alone, defined as 1 when on. A value that differs between variants is a feature's business in the GLSL (`#ifdef MANY_LIGHTS`), so one feature doesn't have two spellings. A feature's own uniforms are loose uniforms under its `#ifdef`, in either form of stage (`Shader`). The combinations are fixed by the build: `getShader` throws for one not compiled, naming it; `findShader` returns null.

A shared block (`ShaderOptions.shared`) is laid out alike in every variant that declares it, which the build checks, refusing a feature that changes it: one `ShaderBlockValues` serves every variant.

Each variant is a shader of its own, included whole in the application, its size the size of its dialects: every combination of n features is 2^n of them, compiled when `ShaderVariantOptions.combinations` is omitted, at most 8 features. A library limits them by compiling only the combinations it draws with, and by declaring as a uniform what doesn't change a stage's inputs.

```haxe
var lit = ShaderVariants.compile("lit.vert", "lit.frag", ["SKINNED", "INSTANCED"], {combinations: [[], ["SKINNED"], ["INSTANCED"]]});
var skinned = lit.getShader(lit.getFeature("SKINNED"));
```

A class that `ShaderValueClasses.buildVariants` creates contains the features as constants (`LitValues.SKINNED`), so the compiler checks them. With `ShaderOptions.file`, `Shaders.watchVariants` replaces each variant in place when the file changes.

```haxe
function new(featureNames:Array<String>, variantFeatures:Array<ShaderFeatures>, shaders:Array<Shader>, ?filePath:String)
static macro function compile(vertex:String, fragment:String, features:Array<String>, ?options:ShaderVariantOptions):ShaderVariants
static macro function compileText(vertex:String, fragment:String, features:Array<String>, ?options:ShaderVariantOptions):ShaderVariants
final featureNames:Array<String>
final shaders:Array<Shader>
final variantFeatures:Array<ShaderFeatures>
var uniforms(get, never):Array<ShaderUniform>
var samplers(get, never):Array<ShaderSampler>
final filePath:Null<String>
var reloadError(default, null):Null<String>
var reloadCount(default, null):Int
final reloadListeners:Array<ShaderVariants -> Void>
function getFeature(name:String):ShaderFeatures
function getFeatures(names:Array<String>):ShaderFeatures
function computeFeatureNames(features:ShaderFeatures):Array<String>
function hasUniform(name:String):Bool
function hasSharedBlock(blockName:String):Bool
function reserveUniform(name:String):ShaderUniform
function reserveUniformPath(path:String):ShaderUniformPath
function reserveSampler(name:String):ShaderSampler
function getAttribute(name:String):ShaderAttribute
function findAttribute(name:String):Null<ShaderAttribute>
function hasSampler(name:String):Bool
function getShader(features:ShaderFeatures):Shader
function findShader(features:ShaderFeatures):Null<Shader>
function getUniform(name:String):ShaderUniform
function findUniform(name:String):Null<ShaderUniform>
function getUniformPath(path:String):ShaderUniformPath
function findUniformPath(path:String):Null<ShaderUniformPath>
function getSampler(name:String):ShaderSampler
function findSampler(name:String):Null<ShaderSampler>
```

- `new`: Creates variants from shaders compiled with the features provided, as the macros do.
  - `featureNames`: The features, in bit order.
  - `variantFeatures`: Each shader's features.
  - `shaders`: The shaders, by the same index.
  - `filePath`: Optional. The asset path of their file.
  - throws `String`: Arrays of different lengths, or one combination listed twice.
- `compile`: Compiles a vertex and a fragment stage once for each combination of features while the application builds, and returns the variants as a value in the application.
  - `vertex`: The vertex stage's file, relative to the file containing the call.
  - `fragment`: The fragment stage's file, relative to the file containing the call.
  - `features`: The features, each a name, bit i of a `ShaderFeatures` the i-th: a constant array at the call or a class's static constant, as the options.
  - `options`: Optional. The combinations, the defines every variant has, includes, shared blocks, a check, and a file: a constant object, at the call or a class's static constant (`Lit.OPTIONS`), so the combinations live in one place.
  - returns: The variants.

  Each variant compiles as `Shader.compile` does, with its features defined and the options' defines.
- `compileText`: Compiles stages from GLSL text known while the application builds once for each combination of features, and returns the variants.
  - `vertex`: The vertex stage's GLSL.
  - `fragment`: The fragment stage's GLSL.
  - `features`: The features, each a name.
  - `options`: Optional. The combinations, defines, includes, shared blocks, a check, and a file.
  - returns: The variants.

  Each stage's text is as `Shader.compileText` accepts it.
- `featureNames`: Gets the features, in order: feature i is bit i of a `ShaderFeatures`.
- `shaders`: Gets the variants compiled, in the order of `variantFeatures`.
- `variantFeatures`: Gets each variant's features, by its index in `shaders`.
- `uniforms`: Gets every uniform's handle any variant declares, each name once.
- `samplers`: Gets every sampled texture's handle any variant declares, each name once.
- `filePath`: Gets the asset path of the variants' file (`ShaderOptions.file`), which `Shaders.watchVariants` watches, or null. It is set whatever the build.
- `reloadError`: Gets why the last change of the variants' file wasn't applied (another set of features, a file that doesn't read), or null.
- `reloadCount`: Gets the number of times a change of the variants' file has replaced them in place, each variant's `reloadCount` moving with it.
- `reloadListeners`: Gets the functions called after each replacement of the variants in place, once every variant, handle and values has followed, in the order added. Each variant's own `Shader.reloadListeners` are called too.
- `getFeature`: Returns a feature by name, as a set of one.
  - `name`: The feature.
  - returns: The set containing it.
  - throws `String`: A name that isn't one of the features.
- `getFeatures`: Returns a combination from its features' names, as data or a by-name layer stores it.
  - `names`: The features' names, in any order.
  - returns: The combination.
  - throws `String`: A name that isn't one of the features.
- `computeFeatureNames`: Returns the names of a combination's features, in bit order, as messages and logs display a combination (`computeFeatureNames(skinned | instanced)` is `["SKINNED", "INSTANCED"]`); `variantFeatures` lists the combinations compiled.
  - `features`: The combination.
  - returns: Its features' names.
- `hasUniform`: Returns whether any variant declares a uniform.
  - `name`: Its path.
  - returns: True when one does.
- `hasSharedBlock`: Returns whether any variant names a shared block.
  - `blockName`: The block's name.
  - returns: True when one does.
- `reserveUniform`: Returns a handle for a uniform that might not be declared by any variant until a replacement, binding when one declares it (`Shader.reserveUniform`).
  - `name`: Its path.
  - returns: The handle, the same each call.
- `reserveUniformPath`: Returns a uniform and element for a bracketed path that might not be declared by any variant until a replacement (`Shader.reserveUniformPath`).
  - `path`: The path.
  - returns: The uniform and the element.
- `reserveSampler`: Returns a handle for a texture that might not be sampled by any variant until a replacement, binding when one samples it.
  - `name`: Its GLSL name.
  - returns: The handle, the same each call.
- `getAttribute`: Returns a vertex attribute, the first variant's that reads it.
  - `name`: Its GLSL name.
  - returns: The attribute.
  - throws `String`: A name the variants don't read.
- `findAttribute`: Locates a vertex attribute that might not be read by any variant.
  - `name`: Its GLSL name.
  - returns: The attribute, or null.
- `hasSampler`: Returns whether any variant samples a texture.
  - `name`: Its GLSL name.
  - returns: True when one does.
- `getShader`: Returns the variant with exactly a combination of features.
  - `features`: The combination.
  - returns: The variant.
  - throws `String`: A combination not compiled, naming its features.
- `findShader`: Locates the variant with exactly a combination of features, which may not have been compiled.
  - `features`: The combination.
  - returns: The variant, or null.
- `getUniform`: Returns the handle of a uniform any variant declares, which works on every variant's values.
  - `name`: Its path, or the name `Shader.withNames` assigned it.
  - returns: The handle, the same each call.
  - throws `String`: A name the variants don't declare; for `lights[0].position`, it names `lights.position` and `getUniformPath`.
- `findUniform`: Locates the handle of a uniform that might not be declared by any variant.
  - `name`: Its path.
  - returns: The handle, or null.
- `getUniformPath`: Returns a uniform and element from a path as GLSL writes it, with brackets or without, from any variant.
  - `path`: The path.
  - returns: The uniform and the element, the same object for the same path.
  - throws `String`: A path whose uniform the variants don't declare, or an index past its elements.
- `findUniformPath`: Locates a uniform and element from a path that might not be declared by any variant.
  - `path`: The path.
  - returns: The uniform and the element, or null: for a uniform the variants don't declare, an index past its elements, or a path naming a struct or a struct's element rather than a field.
- `getSampler`: Returns the handle of a texture any variant samples, which works on every variant's values.
  - `name`: Its GLSL name.
  - returns: The handle, the same each call.
  - throws `String`: A name the variants don't declare.
- `findSampler`: Locates the handle of a texture that might not be sampled by any variant.
  - `name`: Its GLSL name.
  - returns: The handle, or null.
