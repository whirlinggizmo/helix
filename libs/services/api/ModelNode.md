# ModelNode

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/models/ModelNode.hx`](../src/helix/services/models/ModelNode.hx), `import helix.services.models.ModelNode;`
Types of other libraries it names: [`import helix.math.Transform3d;`](../../math/api/Transform3d.md).


Represents a node of a model's file (`ModelData.nodes`): its name, its parent, and where it is at rest. A node may have meshes, as a chest's lid, or mark a place alone, as a hinge or the socket for a sword in a hand.

```haxe
final name:String
final parentIndex:Int
final boneIndex:Int
final rest:Transform3d
```

- `name`: Gets the name: empty when it doesn't have one.
- `parentIndex`: Gets the index of its parent in `ModelData.nodes`, before it; -1 for a root.
- `boneIndex`: Gets the index of the bone it is in `ModelData.skeleton`; -1 for a node that isn't a bone.
- `rest`: Gets where it is at rest, relative to its parent; for a root, relative to the model.
