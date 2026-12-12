# ClipFlip

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/ClipFlip.hx`](../src/helix/platform/ClipFlip.hx), `import helix.platform.ClipFlip;`

Specifies what a pipeline's flip uniform contains, so that an adapter can draw a render target the right way up.

The uniform is the one at `PipelineDesc.flipBlockSlot` and `flipOffset`, in the vertex stage's block of that slot. An adapter whose graphics API stores a target the other way round from how it was created (`IGraphics.createRenderTarget`'s `bottomRowFirst`) flips its draws into it: GL into a target stored top row first, Metal and SDL_GPU into one stored bottom row first. With ClipScale every adapter writes the vec4 there, all four components: (1, -1, 1, 1) in a flipped pass and (1, 1, 1, 1) otherwise, so a shader multiplying `gl_Position` by it is right everywhere. With ViewProjection an adapter negates the y row of the column-major matrix there in a flipped pass. An adapter flips its own copy of the bytes, never the caller's, and reverses the winding with it. A shadow pass is never flipped.

- `ClipFlip.None`: The adapter doesn't touch anything.
- `ClipFlip.ClipScale`: The uniform is a vec4 clip scale that the adapter writes.
- `ClipFlip.ViewProjection`: The uniform is a view-projection matrix whose y row the adapter negates.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (None, ClipScale): what Std.string, interpolation and trace show.
