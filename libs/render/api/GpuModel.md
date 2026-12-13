# GpuModel

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/GpuModel.hx`](../src/helix/render/GpuModel.hx), `import helix.render.GpuModel;`
Types of other libraries it names: [`import helix.geometry.Aabb3d;`](../../geometry/api/Aabb3d.md), [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.services.models.ModelData;`](../../services/api/ModelData.md).


Represents a model on the GPU: its meshes uploaded, its images converted to textures, its materials converted to `Material3d`s over them.

`Renderer.createModel` creates one from helix-services' `ModelData`; `Batch3d.drawModel` draws it, skinned when its bones are provided. It owns its meshes and textures, and `dispose` frees them; its materials may be changed, and a mesh's material swapped through `meshMaterialIndices` or `materials`. Its skeleton, skins and animations are the model's (`model.skeleton`).

```haxe
final model:ModelData
final meshes:Array<GpuMesh3d>
final materials:Array<Material3d>
final meshMaterialIndices:Array<Int>
final textures:Array<Null<Texture2d>>
final bounds:Aabb3d
function computeBounds(transform:Matrix4, ?boneMatrices:Array<Matrix4>, ?out:Aabb3d):Aabb3d
function dispose():Void
```

- `model`: Gets the model it was created from.
- `meshes`: Gets the meshes, beside the model's `meshes`.
- `materials`: Gets the materials, beside the model's `materials`, and one more, white, when a mesh doesn't have one in the file.
- `meshMaterialIndices`: Gets the index of each mesh's material in `materials`, beside it in `meshes`.
- `textures`: Gets the textures, beside the model's `images`; null for an image that is null.
- `bounds`: Gets the box around its meshes at rest, in the model's units.
- `computeBounds`: Returns the box around the model as drawn: each mesh's vertices, a skinned one's posed on the CPU by its skeleton's bones, placed by a transform.
  - `transform`: The model's place in the world.
  - `boneMatrices`: Optional. Each bone's place in the model, as `Batch3d.drawModel` accepts them; the rest pose when omitted.
  - `out`: Optional. Set to the box; a new one when omitted.
  - returns: The box, in world units, or the box emptied for a model without any vertices.

  It is exact, for framing a camera and picking, and processes every vertex.
- `dispose`: Frees its meshes and textures, after the frame being recorded when it contains a draw of them. A second call doesn't do anything.
  A texture of it an application assigned to another material is freed too.
