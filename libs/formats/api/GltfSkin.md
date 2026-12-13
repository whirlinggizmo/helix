# GltfSkin

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfSkin.hx`](../src/helix/formats/gltf/GltfSkin.hx), `import helix.formats.gltf.GltfSkin;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Represents a glTF skin: the nodes a skinned mesh's vertices follow, and how the mesh was bound to them.

```haxe
final name:String
final jointIndices:Array<Int>
final inverseBindMatrices:Array<Matrix4>
final skeletonIndex:Int
```

- `name`: Gets its name: empty when the file doesn't have one.
- `jointIndices`: Gets the indices of its joints in `GltfFile.nodes`; a vertex's `GltfPrimitive.jointIndices` index this.
- `inverseBindMatrices`: Gets each joint's inverse bind matrix, moving a vertex from the mesh's space to the joint's at rest; identities when the file doesn't have any.
- `skeletonIndex`: Gets the node at the skeleton's root, an index into `GltfFile.nodes`, or -1 when the file doesn't name one.
