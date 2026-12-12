# ShaderUniform

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderUniform.hx`](../src/helix/services/shaders/ShaderUniform.hx), `import helix.services.shaders.ShaderUniform;`

Represents a uniform, retrieved once by name, which the values' `write` methods accept: a block member, a struct's field, or a field of an array of structs.

`getUniform` and `findUniform` (`IShaderHandles`) return it. The same name returns the same handle each time. It is never looked up again: when its shader is replaced in place (`Shader.reloadCount`), the shader updates it. A handle works on values of any shader, as on another variant of its set or a shader sharing its block: it is resolved there once, by name, and retained.

An array of structs is not indexed by name. Each of its fields is one uniform whose elements are the array's (`lights.color`, with `elementCount` 4), so per-frame code doesn't build any strings: `values.writeVector3(lightColor, r, g, b, i)`. A by-name layer storing paths like `lights[1].color` converts each to a handle and an element once (`getUniformPath`).

```haxe
final name:String
var type(default, null):ShaderValueType
var elementCount(default, null):Int
var blockName(default, null):String
var shared(default, null):Bool
var active(default, null):Bool
var declared(default, null):Bool
```

- `name`: Gets the name it is retrieved by: its GLSL path (`roughness`, `material.roughness`, `lights.color`), or the name `Shader.withNames` assigned it.
- `type`: Gets its type: its declaration's, or, for one reserved (`reserveUniform`) and not declared yet, `Float` until it is.
- `elementCount`: Gets the number of elements: 1, an array's length, or the length of the array of structs it is a field of.
- `blockName`: Gets the GLSL name of the block it is in: a named block, a shared block's (`ShaderSharedBlock.name`), or `helix_uniforms` for a loose uniform.
- `shared`: Gets a value indicating whether its block is shared (`ShaderOptions.shared`), so it is written on a `ShaderBlockValues`.
- `active`: Gets a value indicating whether its shader's code reads it, as the compiler determines: GL's `glGetUniformLocation` returns -1 for one that isn't, which a layer matching GL (helix-raylib) returns too. Every declared uniform is reflected, read or not. It is the whole uniform's: an array read at any element is active, as the compiler can't determine which elements a dynamic index reads.
- `declared`: Gets a value indicating whether its shader declares it now. False after a reload removed it, or in a variant without it: values written through it are then retained, and written once a reload restores it.
