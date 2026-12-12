# RenderTargetDepth

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/RenderTargetDepth.hx`](../src/helix/platform/RenderTargetDepth.hx), `import helix.platform.RenderTargetDepth;`

Specifies the depth a render target has (`IGraphics.createRenderTarget`).

- `RenderTargetDepth.None`: Without depth: for a pass that draws over the whole target, as a screen effect does, or 2D.
- `RenderTargetDepth.Buffer`: A depth buffer its passes test and write, for 3D drawn into it.
- `RenderTargetDepth.Texture`: A depth texture its passes test and write, which a shader samples after them (`IGraphics.getRenderTargetDepth`), for a shadow map or an effect that reads depth. The target has one sample.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (None, Buffer): what Std.string, interpolation and trace show.
