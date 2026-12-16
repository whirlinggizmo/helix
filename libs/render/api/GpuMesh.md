# GpuMesh

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/GpuMesh.hx`](../src/helix/render/GpuMesh.hx), `import helix.render.GpuMesh;`
Types of other libraries it names: [`import helix.geometry.Aabb3d;`](../../geometry/api/Aabb3d.md), [`import helix.geometry.MeshData;`](../../geometry/api/MeshData.md), [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Represents a mesh on the GPU: its vertices and indices, uploaded once and drawn as often as required (`Batch3d.drawMesh`).

`Renderer.createMesh` creates one from helix-geometry's `MeshData`, and `Renderer.createModel` one for each of a model's meshes. The application frees it with `dispose`. It retains its positions on the CPU, and a skinned mesh its joints and weights, for `computeBounds`; for a skinned mesh it also records each joint's box of the vertices it moves, which `Batch3d` culls by.

```haxe
var vertexCount(default, null):Int
var triangleCount(default, null):Int
final bounds:Aabb3d
var hasJoints(default, null):Bool
var morphTargetCount(default, null):Int
function update(mesh:MeshData):Void
function computeBounds(transform:Matrix4, ?skinning:Array<Matrix4>, ?morphWeights:Array<Float>, ?out:Aabb3d):Aabb3d
function dispose():Void
```

- `vertexCount`: Gets the number of vertices.
- `triangleCount`: Gets the number of triangles.
- `bounds`: Gets the box around its positions as uploaded, in the mesh's own units (a skinned mesh's in its bind pose).
- `hasJoints`: Gets a value indicating whether it has joints and weights, so it is drawn skinned when a skin's matrices are provided.
- `morphTargetCount`: Gets the number of its morph targets: 0 when it doesn't have any.
- `update`: Replaces its vertices and indices with a mesh's, for the draws after it.
  - `mesh`: The mesh. It may have other arrays and another vertex count than before.
  - throws `String`: A mesh without positions, or a disposed one.

  Draws already recorded this frame draw what it contained before. A mesh created `updatedOften` (`Renderer.createMesh`) is replaced in place; another is uploaded again.
- `computeBounds`: Returns the box around the mesh as drawn: its vertices posed by a skin's matrices when provided, on the CPU, then placed by a transform.
  - `transform`: The mesh's place in the world.
  - `skinning`: Optional. Its skin's matrices, as `Batch3d.drawMesh` accepts them; the mesh as uploaded when omitted.
  - `morphWeights`: Optional. Its morph targets' weights, as `Batch3d.drawMesh` accepts them; the mesh isn't morphed when omitted.
  - `out`: Optional. Set to the box; a new one when omitted.
  - returns: The box, in world units.
  - throws `String`: A disposed mesh.

  It is exact where the box culling uses may be larger, so it suits framing a camera and picking. It processes every vertex, so it is for now and then, not every mesh every frame.
- `dispose`: Frees its buffers on the GPU, after the frame being recorded when it contains a draw of it. A second call doesn't do anything.
