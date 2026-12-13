# ShaderVertexPlacement

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/shaders/ShaderVertexPlacement.hx`](../src/helix/services/shaders/ShaderVertexPlacement.hx), `import helix.services.shaders.ShaderVertexPlacement;`
Types of other libraries it names: [`import helix.platform.VertexFormat;`](../../platform/api/VertexFormat.md).


Represents where an attribute is in a vertex buffer's records, at a byte offset: by name, or by slot for a layer that numbers attributes as GL does (raylib's `rlSetVertexAttribute`).

- `slot:Null<Int>`: The attribute's slot, its `layout(location = n)`, for a shader whose slots the layer fixes. Optional; one of `name` and `slot` is set.
- `optional:Null<Bool>`: Whether it may remain unread by a shader, as a mesh's normals remain unread by an unlit shader, unread meaning not declared or declared and not read alike; its bytes are then skipped. Optional; false by default, and an undeclared placement not marked so is refused.
- `offset:Int`: Its byte offset in a record.
- `name:Null<String>`: The attribute's name: its GLSL name, or the name `Shader.withNames` assigned it. Optional; one of `name` and `slot` is set.
- `format:Null<VertexFormat>`: How a record stores it (`VertexFormat`): floats, half floats, or normalized integers read as floats. A format of fewer components than the attribute has reads the rest as 0, 0, 1 as (0, 0, 0, 1) has them (a `Float3` position fed into a `vec4` input reads w 1, as GL feeds it); one of more reads the first ones (a `Byte4Norm` normal into a `vec3`). A matrix uses it for each column, each column its `bytes` after the last. Optional; the attribute's own floats when omitted (`Float3` for a `vec3`, a `Float4` a column for a `mat4`).
