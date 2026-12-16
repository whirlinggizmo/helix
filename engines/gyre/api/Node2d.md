# Node2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Node2d.hx`](../src/helix/gyre/Node2d.hx), `import helix.gyre.Node2d;`, extends `Node`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../../libs/geometry/api/Aabb2d.md), [`import helix.math.Matrix3;`](../../../libs/math/api/Matrix3.md), [`import helix.math.Transform2d;`](../../../libs/math/api/Transform2d.md), [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents a place in a 2D layer's tree: a transform relative to its parent, and the 2D nodes under it.

A node is drawn while it is under a layer's `root` (`SceneLayer2d.root`) and visible. Its world transform is its own transform applied after its parent's world transform. A layer's units are design pixels at a zoom of 1, `x` grows to the right and `y` downward, and a turn is in radians, clockwise on the screen.

A node is drawn before its children, and the children in their order, so a later node is drawn over an earlier one. `sortChildrenByY` draws a node's children from the smallest `y` to the largest, and `zIndex` draws a node over the nodes of the layer with a smaller sum.

A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any frame rate. One changed in `enter` or `update` is drawn as it is. The `computeWorld` computations read the transforms as set, and `computeDrawnPosition` where the node is drawn this frame. A node added to a tree, or moved with `resetInterpolation`, is drawn at its new place without passing through the places between.

```haxe
function new()
var transform(default, null):Transform2d
var processMode:ProcessMode
var opacity(default, set):Float
var sortChildrenByY(default, set):Bool
var zIndex(default, set):Int
var pickable:Bool
var parent(default, null):Node2d
var children(default, null):Array<Node2d>
function add(child:T):T
function remove(child:Node2d):Void
function findChild(name:String):Node2d
function findChildren(name:String, ?out:Array<Node2d>):Array<Node2d>
function resetInterpolation():Void
function computeWorld(?out:Matrix3):Matrix3
function computeWorldPosition(?out:Vector2):Vector2
function computeDrawnPosition(?out:Vector2):Vector2
function computeBounds(?out:Aabb2d):Aabb2d
```

- `new`: Creates an empty node at the origin, with an identity transform.
- `transform`: Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place (`node.transform.position.set(100, 80)`).
- `processMode`: Gets or sets the node's process mode: whether the node and the nodes under it stop while the scene is paused. `Inherit` by default.
  A node at `Inherit` runs as its parent does, and a layer's `root` runs as its layer does (`SceneLayer.processMode`). A camera's follow and shake read it. `Always` is set on a node that runs while the scene is paused.
- `opacity`: Gets or sets the node's opacity, from 0 to 1, clamped. 1 by default. It multiplies the alpha of the node and of every node under it, so a parent at 0.5 draws its children at half their own opacity.
- `sortChildrenByY`: Gets or sets a value indicating whether the node's children are drawn from the smallest `y` to the largest, instead of in their order, for a view from above. False by default. Children at the same `y` are drawn in their order. The `y` read is each child's position as drawn this frame, in the node's units.
- `zIndex`: Gets or sets the node's z index, which is added to its parent's. 0 by default.
  A node is drawn over every node of the layer whose sum is smaller, whatever their places in the tree, and nodes with equal sums are drawn in the tree's order. A layer whose nodes all leave it at 0 is drawn in the tree's order without being sorted.
- `pickable`: Gets or sets a value indicating whether `SceneLayer2d.pick` can return the node and the nodes under it. True by default. A node set false and the nodes under it are drawn, and the node drawn under them at a place is returned instead.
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
- `resetInterpolation`: Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too.
- `computeWorld`: Computes the node's world transform as a matrix, from the layer's units to the node's.
  - `out`: Optional. The matrix written to. Created when omitted.
  - returns: The matrix.

  It is computed from the transforms as the simulation sets them, not as they are drawn between two fixed steps.
- `computeWorldPosition`: Computes the node's position in the layer, as the simulation sets it. See `computeDrawnPosition` for reading where the node is drawn this frame.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in the layer's units.

  The position is the same in `fixedUpdate` and in `update`. Simulation code reads it: movement, collisions, the game's rules.
- `computeDrawnPosition`: Computes where the node is drawn this frame, in the layer. See `computeWorldPosition` for reading the position the simulation sets.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The position, in the layer's units.

  A node moved in fixed steps, or a node under one, is drawn between its last two steps. Any other node is drawn at its world position. Code in `update` that places something on the drawn node reads it: a UI marker, an effect.
- `computeBounds`: Computes the box in the layer that contains everything drawn by the node and the visible nodes under it: each sprite's quad, each shape and each text's box.
  - `out`: Optional. The box written to. Created when omitted.
  - returns: The box, in the layer's units, or null when they don't draw anything. In that case the out is unchanged.

  The box is computed from the transforms as they are set, not as they are drawn between two fixed steps. A turned quad's box contains its four corners.
