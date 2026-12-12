# VertexBuffer

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/VertexBuffer.hx`](../src/helix/platform/VertexBuffer.hx), `import helix.platform.VertexBuffer;`

Represents a vertex buffer that a pipeline reads, by its index in a draw's buffers.

A buffer without attributes is a gap that the draw skips.

- `stride:Int`: The size of one record, in bytes: a multiple of 4, at most 255.
- `instanced:Bool`: Whether each record belongs to an instance rather than a vertex, so the buffer steps once per instance.
- `attributes:Array<VertexAttribute>`: The attributes read from each record.
