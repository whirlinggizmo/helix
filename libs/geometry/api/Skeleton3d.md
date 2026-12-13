# Skeleton3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Skeleton3d.hx`](../src/helix/geometry/Skeleton3d.hx), `import helix.geometry.Skeleton3d;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.math.Transform3d;`](../../math/api/Transform3d.md).


Represents a skeleton: bones, each a parent's child or a root, that skinned meshes' vertices follow, through skins.

A pose is each bone's transform relative to its parent, by its index in `bones`: the rest pose (`computeRestPose`), or an animation's at a time (`Animation3d.computePose`). Each bone's place in the model originates from a pose (`computeWorld`), and a skin's matrices from that (`Skin3d.computeSkinning`). Each method's out array is reused, grown or shrunk to fit, its objects reused.

```haxe
function new(bones:Array<Bone3d>)
final bones:Array<Bone3d>
function findBone(name:String):Int
function computeRestPose(?out:Array<Transform3d>):Array<Transform3d>
function computeWorld(pose:Array<Transform3d>, ?out:Array<Matrix4>):Array<Matrix4>
```

- `new`: Creates a skeleton.
  - `bones`: Its bones, each after its parent.
- `bones`: Gets its bones, each after its parent.
- `findBone`: Returns the index of the first bone of a name.
  - `name`: The name.
  - returns: Its index, or -1 when there isn't one.
- `computeRestPose`: Returns the rest pose: each bone's `rest`, copied.
  - `out`: Optional. Set to the pose, its transforms reused.
  - returns: The pose.
- `computeWorld`: Returns each bone's place in the model for a pose: its transform after its parents'.
  - `pose`: Each bone's transform relative to its parent.
  - `out`: Optional. Set to the matrices, reused.
  - returns: The matrices, by bone.
