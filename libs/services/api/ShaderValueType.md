# ShaderValueType

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/shaders/ShaderValueType.hx`](../src/helix/services/shaders/ShaderValueType.hx), `import helix.services.shaders.ShaderValueType;`

Specifies the GLSL type of a uniform or a vertex attribute, as its GLSL name.

- `ShaderValueType.Float`: One float.
- `ShaderValueType.Vec2`: Two floats.
- `ShaderValueType.Vec3`: Three floats; in a block it has 16 bytes' alignment and 12 of room.
- `ShaderValueType.Vec4`: Four floats.
- `ShaderValueType.Mat2`: A 2x2 matrix of floats, by columns, each column 16 bytes in a block.
- `ShaderValueType.Mat3`: A 3x3 matrix of floats, by columns, each column 16 bytes in a block.
- `ShaderValueType.Mat4`: A 4x4 matrix of floats, by columns.
- `ShaderValueType.Int`: One 32-bit integer.
- `ShaderValueType.Ivec2`: Two integers.
- `ShaderValueType.Ivec3`: Three integers.
- `ShaderValueType.Ivec4`: Four integers.
- `ShaderValueType.Bool`: One `bool`, 4 bytes in a block, written as 0 or 1 (`writeBool`, `writeInt`).
- `ShaderValueType.Bvec2`: Two `bool`s.
- `ShaderValueType.Bvec3`: Three `bool`s.
- `ShaderValueType.Bvec4`: Four `bool`s.
- `ShaderValueType.Uint`: One 32-bit unsigned integer, written as an `Int`'s bits (`writeInt`).
- `ShaderValueType.Uvec2`: Two unsigned integers.
- `ShaderValueType.Uvec3`: Three unsigned integers.
- `ShaderValueType.Uvec4`: Four unsigned integers.

```haxe
var componentCount(get, never):Int
var columnCount(get, never):Int
var integer(get, never):Bool
```

- `componentCount`: Gets the number of components in one column: 1 for a scalar, 2 to 4 for a vector, a matrix's rows.
- `columnCount`: Gets the number of columns: a matrix's 2 to 4, and 1 for anything else. As a vertex attribute, a matrix uses a slot a column.
- `integer`: Gets a value indicating whether it contains integers, unsigned integers or bools rather than floats.
