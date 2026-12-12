# IShaderHandles

[Back to the library](README.md)

*interface* in [`libs/services/src/helix/services/shaders/IShaderHandles.hx`](../src/helix/services/shaders/IShaderHandles.hx), `import helix.services.shaders.IShaderHandles;`

Defines locating what a shader, or any variant of a set, declares: `Shader` and `ShaderVariants` implement it, so a by-name layer works over either.

A `get` form throws for a name that isn't declared, listing what is declared and, for a path written with brackets, the spelling it accepts; a `find` form returns null. On a set, a name is located when any variant declares it.

```haxe
var uniforms(get, never):Array<ShaderUniform>
var samplers(get, never):Array<ShaderSampler>
function hasUniform(name:String):Bool
function hasSampler(name:String):Bool
function getUniform(name:String):ShaderUniform
function findUniform(name:String):Null<ShaderUniform>
function getUniformPath(path:String):ShaderUniformPath
function findUniformPath(path:String):Null<ShaderUniformPath>
function getSampler(name:String):ShaderSampler
function findSampler(name:String):Null<ShaderSampler>
function hasSharedBlock(blockName:String):Bool
function reserveUniform(name:String):ShaderUniform
function reserveUniformPath(path:String):ShaderUniformPath
function reserveSampler(name:String):ShaderSampler
function getAttribute(name:String):ShaderAttribute
function findAttribute(name:String):Null<ShaderAttribute>
```

- `uniforms`: Gets every uniform's handle: each block member, struct field and field of an array of structs, in block order. On a set, every variant's, each name once.
- `samplers`: Gets every sampled texture's handle, in slot order; on a set, every variant's, each name once.
- `hasUniform`: Returns whether a uniform is declared.
  - `name`: Its path, or the name `Shader.withNames` assigned it.
  - returns: True when it is declared (on a set, by any variant).
- `hasSampler`: Returns whether a texture is sampled.
  - `name`: Its GLSL name, or the name `Shader.withNames` assigned it.
  - returns: True when it is declared (on a set, by any variant).
- `getUniform`: Returns the handle of a uniform.
  - `name`: Its path (`roughness`, `material.roughness`, `lights.color`), or the name `Shader.withNames` assigned it.
  - returns: The handle, the same each call.
  - throws `String`: A name that isn't declared; for `lights[0].position`, it names `lights.position` and `getUniformPath`.
- `findUniform`: Locates the handle of a uniform that may not be declared.
  - `name`: Its path, or the name `Shader.withNames` assigned it.
  - returns: The handle, the same each call, or null.
- `getUniformPath`: Returns a uniform and element from a path as GLSL writes it, with brackets (`pointLights[1].color`, `bones[3]`), or without.
  - `path`: The path.
  - returns: The uniform and the element, the same object for the same path.
  - throws `String`: A path whose uniform isn't declared, or an index past its elements.
- `findUniformPath`: Locates a uniform and element from a path that may not be declared.
  - `path`: The path.
  - returns: The uniform and the element, or null: for a uniform that isn't declared, an index past its elements, a path naming a struct or a struct's element rather than a field (`lights[1]`, `lights`).
- `getSampler`: Returns the handle of a sampled texture.
  - `name`: Its GLSL name, or the name `Shader.withNames` assigned it.
  - returns: The handle, the same each call.
  - throws `String`: A name that isn't declared.
- `findSampler`: Locates the handle of a sampled texture that may not be declared.
  - `name`: Its GLSL name, or the name `Shader.withNames` assigned it.
  - returns: The handle, or null.
- `hasSharedBlock`: Returns whether a shared block is named (`ShaderOptions.shared`).
  - `blockName`: The block's name.
  - returns: True when it is (on a set, by any variant).
- `reserveUniform`: Returns a handle for a uniform that may be declared only after a replacement, binding when it is (`Shader.reserveUniform`).
  - `name`: Its path.
  - returns: The handle, the same each call.
- `reserveUniformPath`: Returns a uniform and element for a bracketed path that may be declared only after a replacement.
  - `path`: The path.
  - returns: The uniform and the element.
- `reserveSampler`: Returns a handle for a texture that may be sampled only after a replacement, binding when it is.
  - `name`: Its GLSL name.
  - returns: The handle, the same each call.
- `getAttribute`: Returns a vertex attribute (on a set, the first variant's that reads it).
  - `name`: Its GLSL name, or the name `Shader.withNames` assigned it.
  - returns: The attribute.
  - throws `String`: A name that isn't declared.
- `findAttribute`: Locates a vertex attribute that may not be read.
  - `name`: Its GLSL name.
  - returns: The attribute, or null.
