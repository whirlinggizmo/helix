# Collider3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Collider3d.hx`](../src/helix/gyre/Collider3d.hx), `import helix.gyre.Collider3d;`, extends `Node3d`

Represents a shape in a 3D layer that stops bodies (`Body3d`), or a trigger that they pass through.

It isn't drawn: a model is added under it or beside it. Its shape's middle is at its node, and it moves, turns and is scaled with the node: a box is turned, and a capsule tilted, as the node is. It may be a child of any node, such as a moving one or one following a bone (`Model3d.createBoneColliders`). A body doesn't meet a collider above it or under it in the tree.

A solid collider that the application moves also moves the bodies standing on it, and pushes the bodies it moves into. One moved far in one step pushes every body on its way. To place it elsewhere at once, set `enabled` to false for a step.

```haxe
var floor = world.root.add(new Collider3d(new BoxShape(40, 1, 40)));
floor.transform.position.set(0, -0.5, 0);

var coin = world.root.add(new Collider3d(new SphereShape(0.5)));
coin.isTrigger = true;
coin.onEnter = other -> if (other == player) coin.dispose();
```

A collider whose shape doesn't have a size, or whose place isn't a number, isn't tested. Whether it is drawn doesn't matter (`Node.visible`).

```haxe
function new(shape:ColliderShape3d)
var shape(default, set):ColliderShape3d
var isTrigger:Bool
var oneWay:Bool
var enabled:Bool
var group:Int
var mask:Int
var onEnter:Null<Collider3d -> Void>
var onExit:Null<Collider3d -> Void>
```

- `new`: Creates a collider.
  - `shape`: The shape.
- `shape`: Gets or sets the shape, which other colliders may share. A body's is a `BodyShape3d`: a `MeshShape3d` set on a body throws.
- `isTrigger`: Gets or sets a value indicating whether the collider is a trigger, which bodies pass through. False by default: bodies are stopped by it. A trigger's touches are reported as a solid's (`onEnter`, `onExit`). Bodies don't stop each other: on a `Body3d` it only states whether `SceneLayer3d.castRay` passes through it.
- `oneWay`: Gets or sets a value indicating whether bodies are stopped only when landing on it from above. False by default.
  Above is the layer's +y, whatever the collider's turn: a body is stopped by a surface that faces up within 45 degrees, whatever the body's `Body3d.maxSlope`. It passes through from any other side, and is stopped once it is wholly above. A `SceneLayer3d.castRay` meets it alike.
- `enabled`: Gets or sets a value indicating whether the collider is tested. True by default. A body set false doesn't move.
- `group`: Gets or sets the bits of the groups that the collider belongs to. 1 by default.
- `mask`: Gets or sets the bits of the groups that the collider meets. -1, every group, by default. Two colliders meet when each one's mask includes the other's group.
- `onEnter`: Gets or sets the function called in the fixed step in which another collider begins touching this one, or null.
  Touches are between a body and another collider: a solid, a trigger or a body. Two colliders that aren't bodies don't touch. A body touches a solid that it rests against or that moves into it, and a trigger or a body that it overlaps. A body that passes through a thin one in a step has touched it.

  It is called after every body has moved, and may dispose of, move or disable any collider, add others, or change the scene. Each of the two colliders' is called, unless that one is disposed.
- `onExit`: Gets or sets the function called in the fixed step in which another collider stops touching this one, or null.
  A collider that is disposed, removed from the layer or disabled stops its touches: it is called in the next step, unless this collider is the one disposed. It isn't called as a scene ends.
