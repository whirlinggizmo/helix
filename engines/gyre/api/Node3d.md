# Node3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Node3d.hx`](../src/helix/gyre/Node3d.hx), `import helix.gyre.Node3d;`, extends `Node`
Types of other libraries it names: [`import helix.geometry.Aabb3d;`](../../../libs/geometry/api/Aabb3d.md), [`import helix.math.Matrix4;`](../../../libs/math/api/Matrix4.md), [`import helix.math.Transform3d;`](../../../libs/math/api/Transform3d.md), [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md).


Represents a place in a scene's 3D tree: a transform relative to its parent, and the 3D nodes under it.

A node is drawn while it is under a layer's `root` (`SceneLayer3d.root`) and visible. Its world transform is its own transform applied after its parent's world transform.

A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any frame rate. One changed in `enter` or `update` is drawn as it is. The `computeWorld` computations read the transforms as set, and the `computeDrawn` ones where the node is drawn this frame. A node added to a tree, or moved with `resetInterpolation`, is drawn at its new place without passing through the places between.

```haxe
function new()
var transform(default, null):Transform3d
function resetInterpolation():Void
var processMode:ProcessMode
var pickable:Bool
var parent(default, null):Node3d
var children(default, null):Array<Node3d>
function add(child:T):T
function remove(child:Node3d):Void
function findChild(name:String):Node3d
function findChildren(name:String, ?out:Array<Node3d>):Array<Node3d>
function computeWorld(?out:Matrix4):Matrix4
function computeWorldPosition(?out:Vector3):Vector3
function computeDrawnPosition(?out:Vector3):Vector3
function computeWorldDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function computeDrawnDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function computeBounds(?out:Aabb3d):Aabb3d
```

- `new`: Creates an empty node at the origin, with an identity transform.
- `transform`: Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place (`node.transform.position.set(0, 1, 0)`).
- `resetInterpolation`: Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too.
- `processMode`: Gets or sets the node's process mode: whether the animations and particles of the node and the nodes under it stop while the scene is paused. `Inherit` by default.
  A node at `Inherit` runs as its parent does, and a layer's `root` runs as its layer does (`SceneLayer.processMode`), so a tree left at `Inherit` stops as a whole. `Always` is set on a node that runs while the scene is paused, such as a pause menu's 3D preview.
- `pickable`: Gets or sets a value indicating whether `SceneLayer3d.pick` and `SceneLayer3d.pickRay` can return the node and the nodes under it. True by default. A node set false and the nodes under it are drawn, and the nearest node behind them is returned instead.
- `parent`: Gets the node's parent, or null when the node isn't in a tree.
- `children`: Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add` and `remove`.
- `add`: Adds a node under this one. A node that already has a parent is removed from that parent first.
  - `child`: The node to add.
  - returns: The child, so that a node is created, added and assigned in one line.
- `remove`: Removes a node from under this one. A node that isn't a child is ignored.
  - `child`: The node to remove. It isn't disposed, and may be added again.
- `findChild`: Returns the first node under this one that has the provided name. The children are searched before their own children.
  - `name`: The name to locate.
  - returns: The node, or null when there isn't one.
- `findChildren`: Returns every node under this one that has the provided name, at any depth.
  - `name`: The name to locate.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The array, empty when there aren't any.
- `computeWorld`: Computes the node's world transform as a matrix.
  - `out`: Optional. The matrix written to. Created when omitted.
  - returns: The matrix.

  It is computed from the transforms as the simulation sets them, not as they are drawn between two fixed steps.
- `computeWorldPosition`: Computes the node's position in the world, as the simulation sets it. See `computeDrawnPosition` for reading where the node is drawn this frame.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in world units.

  The position is the same in `fixedUpdate` and in `update`. Simulation code reads it: movement, collisions, the game's rules.
- `computeDrawnPosition`: Computes where the node is drawn this frame, in the world. See `computeWorldPosition` for reading the position the simulation sets.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in world units.

  A node moved in fixed steps, or a node under one, is drawn between its last two steps. Any other node is drawn at its world position. Code in `update` that places something on the drawn node reads it: a camera, a UI marker, an effect.

  The steps are recorded from the first call, so until the next step the drawn position is the world position.
- `computeWorldDirection`: Computes a direction in the node's local space as a direction in the world, as the simulation sets the transforms. See `computeDrawnDirection` for reading the direction as drawn this frame.
  - `x`: The direction's x, in the node's local space.
  - `y`: The direction's y.
  - `z`: The direction's z.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The direction, of length 1, or 0 for a direction of length 0.

  The direction is rotated and scaled by the node's and its parents' transforms, then normalized. `(0, 0, -1)` is the node's forward. Simulation code reads it.
- `computeDrawnDirection`: Computes a direction in the node's local space as a direction in the world, as the node is drawn this frame. See `computeWorldDirection` for reading the direction the simulation sets.
  - `x`: The direction's x, in the node's local space.
  - `y`: The direction's y.
  - `z`: The direction's z.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The direction, of length 1, or 0 for a direction of length 0.

  A node turned in fixed steps, or a node under one, is drawn between its last two steps. Code in `update` that aims something along the drawn node reads it: a camera, an effect.
- `computeBounds`: Computes the box in the world that contains everything drawn by the node and the nodes under it.
  - `out`: Optional. The box written to. Created when omitted.
  - returns: The box, or null when they don't draw anything. In that case the out is unchanged.

  It is computed from the transforms as they are set, not as they are drawn between two fixed steps. A sprite's box is the one around the sphere the sprite reaches in any facing.
