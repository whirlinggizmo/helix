# DepthTest

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/DepthTest.hx`](../src/helix/platform/DepthTest.hx), `import helix.platform.DepthTest;`

Specifies which fragments a pipeline's depth test passes, compared with the depth already in the target.

- `DepthTest.Off`: The depth buffer is off for the draws: fragments aren't tested, so every fragment is drawn, and depth isn't written whatever `PipelineDesc.depthWrite` specifies.
- `DepthTest.LessEqual`: Fragments as near as or nearer than the depth there pass. This is the usual test.
- `DepthTest.Greater`: Fragments farther than the depth there pass, so only what is hidden behind something drawn before is drawn.
- `DepthTest.Always`: Every fragment passes, and its depth is written as `PipelineDesc.depthWrite` specifies: the depth buffer is on, unlike `Off`, so a draw can lay down depth without testing it.
- `DepthTest.Less`: Fragments nearer than the depth there pass; one exactly as near doesn't, so a second draw of the same surface doesn't replace the first.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Off, LessEqual): what Std.string, interpolation and trace show.
