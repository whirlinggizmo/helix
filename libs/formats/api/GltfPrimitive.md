# GltfPrimitive

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfPrimitive.hx`](../src/helix/formats/gltf/GltfPrimitive.hx), `import helix.formats.gltf.GltfPrimitive;`

Represents one primitive of a glTF mesh: its vertices, read from their accessors, its indices and its material.

Each attribute is every component of every vertex in order, as floats: a normalized integer is scaled to 0..1 when unsigned and -1..1 when signed, any other value is as the file has it. Positions, normals and tangents are in the mesh's own units: the nodes' transforms aren't applied. Only the first set of texture coordinates (`TEXCOORD_0`), of colors (`COLOR_0`) and of joints and weights (`JOINTS_0`, `WEIGHTS_0`) is read.

```haxe
final mode:Int
final positions:Array<Float>
final normals:Null<Array<Float>>
final tangents:Null<Array<Float>>
final jointIndices:Null<Array<Int>>
final weights:Null<Array<Float>>
final texCoords:Null<Array<Float>>
final colors:Null<Array<Float>>
final indices:Null<Array<Int>>
final materialIndex:Int
```

- `mode`: Gets what the primitive draws, glTF's `mode`: 0 points, 1 lines, 2 a line loop, 3 a line strip, 4 triangles, 5 a triangle strip, 6 a triangle fan. Defaults to 4.
- `positions`: Gets the vertices' positions, `POSITION`: x, y and z for each vertex. Empty when the primitive doesn't have any.
- `normals`: Gets the vertices' normals, `NORMAL`: x, y and z for each vertex, or null when the primitive doesn't have any.
- `tangents`: Gets the vertices' tangents, `TANGENT`: x, y, z and w for each vertex, w 1 or -1 for the bitangent's side, or null when the primitive doesn't have any.
- `jointIndices`: Gets the vertices' joints, `JOINTS_0`: four indices into its node's skin's `jointIndices` for each vertex, or null when it doesn't have any.
- `weights`: Gets the vertices' weights, `WEIGHTS_0`: four for each vertex, one for each of its joints, or null when it doesn't have any.
- `texCoords`: Gets the vertices' texture coordinates, `TEXCOORD_0`: u and v for each vertex, v down from the image's top, or null when the primitive doesn't have any.
- `colors`: Gets the vertices' colors, `COLOR_0`: red, green, blue and alpha for each vertex, each 0 to 1 (alpha 1 when the file has three components), or null when the primitive doesn't have any.
- `indices`: Gets the vertices' indices, or null when the primitive doesn't have any and its vertices are drawn in order.
- `materialIndex`: Gets the index of the primitive's material in `GltfFile.materials`, or -1 when it doesn't have one (glTF's default material).
