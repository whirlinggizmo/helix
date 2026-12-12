# TargetDepth

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/TargetDepth.hx`](../src/helix/render/TargetDepth.hx), `import helix.render.TargetDepth;`

Specifies the depth a render target has; its multisampling is chosen apart (`Renderer.createRenderTarget`'s `msaaSampleCount`).

- `TargetDepth.None`: Without depth: for a pass that draws over the whole target, as a screen effect does, or 2D.
- `TargetDepth.Buffer`: A depth buffer, for 3D drawn into it.
- `TargetDepth.Texture`: A depth buffer that can be sampled after the pass (`RenderTarget2d.depthTexture`), for effects that read depth: fog, depth of field, ambient occlusion, soft particles.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (None, Buffer): what Std.string, interpolation and trace show.
