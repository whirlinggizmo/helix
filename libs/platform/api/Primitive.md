# Primitive

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Primitive.hx`](../src/helix/platform/Primitive.hx), `import helix.platform.Primitive;`

Specifies what a pipeline's draws produce.

- `Primitive.Triangles`: Triangles, three vertices or indices each.
- `Primitive.Lines`: Lines, two vertices or indices each.
- `Primitive.Points`: Points, one vertex or index each, drawn one pixel in size on every graphics adapter; culling ignores them.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Triangles, Lines): what Std.string, interpolation and trace show.
