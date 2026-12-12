# PipelineDesc

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/PipelineDesc.hx`](../src/helix/platform/PipelineDesc.hx), `import helix.platform.PipelineDesc;`

Represents everything a pipeline fixes for the draws through it.

`IGraphics.createPipeline` creates a pipeline from it. An adapter creates what the description specifies and doesn't have any other information about the program.

- `shader:Int`: The program, as an `IGraphics.createShader` handle.
- `primitive:Primitive`: The primitive the draws produce.
- `indexed:Bool`: Whether the draws are indexed, by uint32 indices.
- `flipOffset:Null<Int>`: The byte offset in its block of the uniform `flip` reads. Optional; 0 when omitted. The adapter flips its own copy of the bytes as it uploads them, never the caller's, and reverses the winding with it, so `clockwise` and `cull` apply in a target and on the screen alike.
- `flipBlockSlot:Null<Int>`: The slot of the vertex stage's block containing the uniform `flip` reads. Optional; 0 when omitted.
- `flip:ClipFlip`: How a draw into a render target is oriented the right way up, and through which uniform: the one at `flipBlockSlot` and `flipOffset`.
- `depthWrite:Bool`: Whether the draws write depth, where the test is on.
- `depthTest:DepthTest`: The depth test. `Off` disables the depth buffer for the draws: fragments aren't tested and depth isn't written.
- `depthSlopeBias:Null<Float>`: The slope depth bias, scaled by how steeply the triangle's depth changes across a pixel and added with `depthBias`, so a surface seen edge-on receives more. Omitted, 0.
- `depthOnly:Bool`: Whether the draws write depth alone, for a shadow pass.
- `depthBias:Null<Float>`: The constant depth bias, in units of the smallest difference the target's depth resolves, added to each fragment's depth before the test and the write: positive pushes the draws away from the eye, negative pulls them nearer, so a decal wins over the surface under it and a shadow caster is lifted off itself. Omitted, 0.
- `cull:CullFace`: Which faces are culled.
- `colorWrite:Null<ColorChannels>`: The color channels the draws write; omitted, all of them. A channel omitted retains the target's value, blended or not. Depth is written as `depthWrite` specifies, and a depth-only pipeline doesn't write any color whatever this contains.
- `clockwise:Bool`: Whether clockwise winding is the front face.
- `buffers:Array<VertexBuffer>`: The vertex buffers' layouts, by their index in a draw's buffers: at most 8, with at most 16 attributes across them, each at a slot from 0 to 15, as every adapter accepts them.
- `blend:Blend`: How the colors are combined with the target's.
- `attributeConstants:Null<Array<{values:Array<Float>, slot:Int}>>`: What attributes not fed by any buffer read, by slot: up to four floats each, the rest 0, 0, 1 as (0, 0, 0, 1) has them, the same for every vertex and instance. Optional; a slot without a constant reads (0, 0, 0, 1). A constant for a slot a buffer feeds is refused.
