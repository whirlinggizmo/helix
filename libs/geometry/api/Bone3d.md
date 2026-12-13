# Bone3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Bone3d.hx`](../src/helix/geometry/Bone3d.hx), `import helix.geometry.Bone3d;`
Types of other libraries it names: [`import helix.math.Transform3d;`](../../math/api/Transform3d.md).


Represents a bone of a skeleton: its name, its parent, and where it is at rest.

```haxe
function new(name:String, parentIndex:Int, rest:Transform3d)
final name:String
final parentIndex:Int
final rest:Transform3d
```

- `new`: Creates a bone.
  - `name`: Its name.
  - `parentIndex`: Its parent's index, before it; -1 for a root.
  - `rest`: Where it is at rest.
- `name`: Gets its name: empty when it doesn't have one.
- `parentIndex`: Gets the index of its parent in its skeleton's `bones`, before it; -1 for a root.
- `rest`: Gets where it is at rest, relative to its parent; for a root, relative to the model, with whatever placed it there.
