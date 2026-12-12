# PolygonMode3d

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/PolygonMode3d.hx`](../src/helix/render/PolygonMode3d.hx), `import helix.render.PolygonMode3d;`

Specifies how a `Batch3d` draws the triangles of a mesh or of `drawTriangles`: filled, as their edges, or as their corners.

- `PolygonMode3d.Fill`: Filled: the triangles themselves.
- `PolygonMode3d.Lines`: Each triangle's edges, as one-pixel lines: raylib's wire mode, three.js's `wireframe`.
- `PolygonMode3d.Points`: Each triangle's corners, as points of `Batch3d.pointSize`: raylib's point mode, three.js's `Points`. Points of one pixel are drawn a point an index for an indexed mesh, so a corner shared by triangles is drawn once each, as raylib draws them. A mesh's larger points are drawn once a vertex, each a square created in the vertex stage, and an instanced mesh's a GPU draw for each copy.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Fill, Lines): what Std.string, interpolation and trace show.
