# Skin3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Skin3d.hx`](../src/helix/geometry/Skin3d.hx), `import helix.geometry.Skin3d;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Represents a skin: the bones of a skeleton a mesh's vertices follow, and how each vertex was bound to them. A vertex's `jointIndices` index this skin's `boneIndices`, not the skeleton's.

```haxe
function new(name:String, boneIndices:Array<Int>, inverseBinds:Array<Matrix4>)
final name:String
final boneIndices:Array<Int>
final inverseBinds:Array<Matrix4>
function computeSkinning(world:Array<Matrix4>, ?out:Array<Matrix4>):Array<Matrix4>
```

- `new`: Creates a skin.
  - `name`: Its name.
  - `boneIndices`: The indices of its bones in the skeleton's.
  - `inverseBinds`: Each one's inverse bind matrix.
- `name`: Gets its name: empty when it doesn't have one.
- `boneIndices`: Gets the indices of its bones in the skeleton's `bones`.
- `inverseBinds`: Gets each of its bones' inverse bind matrix, moving a vertex from the mesh's space to the bone's as the mesh was bound.
- `computeSkinning`: Returns the matrices a mesh of this skin is moved by, from each bone's place in the model (`Skeleton3d.computeWorld`): each of its bones' inverse bind, then its place, so a skinned vertex arrives in the model's space. For a shader's joint matrices, or `MeshData.computeSkinned`.
  - `world`: Each of the skeleton's bones' place in the model.
  - `out`: Optional. Set to the matrices, reused, grown or shrunk to fit.
  - returns: The matrices, by this skin's bone.
