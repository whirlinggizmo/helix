# VertexAttribute

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/VertexAttribute.hx`](../src/helix/platform/VertexAttribute.hx), `import helix.platform.VertexAttribute;`

Represents a vertex attribute that a pipeline reads from one of its buffers.

- `slot:Int`: The shader's input slot, 0 to 15. The input must be a float one (`float`, `vecN` or a matrix's column).
- `offset:Int`: The byte offset within each record: a multiple of 4, its format's `bytes` ending within the record.
- `format:VertexFormat`: How its values are stored.
