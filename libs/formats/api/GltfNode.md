# GltfNode

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfNode.hx`](../src/helix/formats/gltf/GltfNode.hx), `import helix.formats.gltf.GltfNode;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.math.Transform3d;`](../../math/api/Transform3d.md).


Represents one node of a glTF model: its name, its mesh, its children and its transform relative to its parent.

A node is read from the file's `nodes`, as `GltfFile.nodes` lists them; its children and its mesh are indices into `GltfFile.nodes` and `GltfFile.meshes`. A node's world transform is its own composed with its ancestors', from a root in `GltfFile.sceneNodeIndices` down.

```haxe
final name:String
final meshIndex:Int
final childIndices:Array<Int>
final transform:Matrix4
final local:Transform3d
final skinIndex:Int
final extras:GltfExtras
```

- `name`: Gets the node's name: empty when the file doesn't have one.
- `meshIndex`: Gets the index of the node's mesh in `GltfFile.meshes`, or -1 when it doesn't have one.
- `childIndices`: Gets the indices of the node's children in `GltfFile.nodes`: empty when it doesn't have any.
- `transform`: Gets the node's transform relative to its parent: its `matrix`, or its scale, then rotation, then translation, applied in that order. Identity when the file doesn't have one.
- `local`: Gets the node's translation, rotation and scale relative to its parent: as the file writes them, or its matrix decomposed; an animation's channels replace these.
- `skinIndex`: Gets the index of the node's skin in `GltfFile.skins`, or -1 when it doesn't have one.
- `extras`: Gets the node's custom properties, its `extras`: a Blender object's custom properties. Empty when it doesn't have any.
