# Camera3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Camera3d.hx`](../src/helix/gyre/Camera3d.hx), `import helix.gyre.Camera3d;`, extends `Node3d`
Types of other libraries it names: [`import helix.geometry.Ray3d;`](../../../libs/geometry/api/Ray3d.md), [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md).


Represents the point of view a 3D layer's nodes are drawn from. A layer has one, `SceneLayer3d.camera`.

The view's aspect follows the window. The vertical field of view is retained when the window is resized, so the same height of the world is framed at every size.

```haxe
function new()
var fieldOfView(default, set):Float
var near:Float
var far:Float
var target(default, null):Node3d
var followOffset(default, null):Vector3
var followSmoothing(default, set):Float
function follow(target:Node3d, offsetX:Float, offsetY:Float, offsetZ:Float):Void
function isInView(x:Float, y:Float, z:Float, ?margin:Float = 0):Bool
function computeRay(x:Float, y:Float, ?out:Ray3d):Ray3d
function project(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
```

- `fieldOfView`: Gets or sets the vertical field of view, in radians, from 0.01 to 3, clamped. π/4 by default.
- `near`: Gets or sets the nearest distance drawn, in world units. 0.1 by default.
- `far`: Gets or sets the farthest distance drawn, in world units. 1000 by default.
- `target`: Gets the node followed, or null when the camera isn't following one.
- `followOffset`: Gets the camera's offset from the node followed, in world units. It is read and set in place (`camera.followOffset.set(0, 11.5, 8)`).
- `followSmoothing`: Gets or sets how many seconds the camera requires to cover most of the distance to the followed node. 0.15 by default. At 0 the camera is moved at once. A negative value is clamped to 0.
- `follow`: Follows a node. Each frame the camera is moved toward the node's drawn position plus `followOffset`, and rotated to face the node. The drawn position is used, so a node moved in fixed steps is followed without a judder.
  - `target`: The node to follow, or null to stop following.
  - `offsetX`: The camera's offset from the node on x, in world units.
  - `offsetY`: The offset on y.
  - `offsetZ`: The offset on z.

  The camera is moved after the fixed steps and before `update`, so `project`, `computeRay` and `isInView` in `update` read the camera of this frame. When `update` moves the node or the camera, the move is computed again before the frame is drawn, once a frame.

  The first frame after a new target is set places the camera at once. The camera moves by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`. A disposed target ends the follow.
- `isInView`: Returns whether a point in the world is in the camera's view.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `margin`: Optional. A point this far outside the view is still counted as in view, in world units. 0 by default.
- `computeRay`: Computes the ray from the camera through a point of the design size, for picking.
  - `x`: The point's x, in design pixels.
  - `y`: The point's y, in design pixels.
  - `out`: Optional. The ray written to. Created when omitted.
  - returns: The ray.
- `project`: Computes where a point in the world is drawn, in design pixels, so that a UI node can be placed over it.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector written to. Created when omitted. Its z is the depth, which is below 0 or above 1 when the point is outside the view.
  - returns: The point.
