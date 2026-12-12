# ShaderVertexConstant

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/shaders/ShaderVertexConstant.hx`](../src/helix/services/shaders/ShaderVertexConstant.hx), `import helix.services.shaders.ShaderVertexConstant;`

Represents the value an attribute reads when it isn't fed by any buffer, as raylib's `rlSetVertexAttributeDefault` sets one (a vertex color white): the same for every vertex.

- `values:Array<Float>`: The value's components, up to four; the rest are 0, 0, 1 as GL's default (0, 0, 0, 1) has them. A matrix attribute has four a column, column by column (16 for a `mat4`): past four, each four are the next slot's.
- `slot:Null<Int>`: The attribute's slot. Optional; one of `name` and `slot` is set.
- `name:Null<String>`: The attribute's name. Optional; one of `name` and `slot` is set.
