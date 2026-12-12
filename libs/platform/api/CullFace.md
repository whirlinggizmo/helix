# CullFace

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/CullFace.hx`](../src/helix/platform/CullFace.hx), `import helix.platform.CullFace;`

Specifies which faces of a pipeline's triangles are not drawn.

- `CullFace.None`: Faces aren't culled, so both sides are drawn.
- `CullFace.Back`: Back faces, the ones facing away, are culled. This skips the far side of a closed surface.
- `CullFace.Front`: Front faces are culled, so only a surface's far side is drawn, as for an outline's shell.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (None, Back): what Std.string, interpolation and trace show.
