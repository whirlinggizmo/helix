# MeshShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/MeshShapeSettings.hx`](../src/helix/jolt/MeshShapeSettings.hx), `import helix.jolt.MeshShapeSettings;`, extends `ShapeSettings`

Represents what a mesh shape is built from: triangles, for a static body such as a level's floors and walls.

```haxe
var settings = MeshShapeSettings.sFromBuffers(mesh.vertices, mesh.indices);
var level = settings.Create().Get();
```

```haxe
function new(?inVertices:VertexList, ?inTriangles:IndexedTriangleList)
static function sFromBuffers(inVertices:haxe.io.Float32Array, ?inIndices:haxe.io.UInt32Array):MeshShapeSettings
var mTriangleVertices:VertexList
var mIndexedTriangles:IndexedTriangleList
var mMaxTrianglesPerLeaf:Int
function Sanitize():Void
```

- `new`: Creates the settings.
  - `inVertices`: Optional. The vertices; empty when omitted.
  - `inTriangles`: Optional. The triangles; empty when omitted.
- `sFromBuffers`: Returns settings for a mesh's vertices and indices as a renderer stores them, such as helix-raylib's `Mesh`: an extra of helix-jolt's.
  - `inVertices`: Three floats a vertex: x, y and z, in meters.
  - `inIndices`: Optional. Three indices a triangle, counterclockwise seen from the front. When omitted, every three vertices are a triangle.
  - returns: The settings.
- `mTriangleVertices`: Gets or sets the vertices, in meters.
- `mIndexedTriangles`: Gets or sets the triangles.
- `mMaxTrianglesPerLeaf`: Gets or sets the most triangles in a leaf of the shape's tree, 1 to 8. Defaults to 8.
- `Sanitize`: Removes the triangles of zero area, and the ones repeated.
