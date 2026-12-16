# Camera2d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Camera2d.hx`](../src/helix/gyre/Camera2d.hx), `import helix.gyre.Camera2d;`, extends `Node2d`
Types of other libraries it names: [`import helix.math.Vector2;`](../../../libs/math/api/Vector2.md).


Represents the view a 2D layer's nodes are drawn through. A layer has one, `SceneLayer2d.camera`.

The camera's position is the middle of the view, in the layer's units, and its rotation turns the view: the layer is drawn turned the other way. Its scale is ignored, and `zoom` sizes what it displays. The view is the window's visible area, so a larger window displays more of the layer at the same zoom.

A new layer's camera is placed so the layer's origin is the window's top left corner: its position is half the visible area's size, and a node at 100, 80 is drawn where a `UiImage` at 100, 80 is. A camera whose position the application doesn't change follows the window's size, so the origin remains at the top left corner after a resize. Once the application moves the camera, or calls `follow` or `fit`, the camera stays where it is set.

```haxe
function new()
var zoom(default, set):Float
var target(default, null):Node2d
var followOffset(default, null):Vector2
var followSmoothing(default, set):Float
function follow(target:Node2d, offsetX:Float, offsetY:Float):Void
function setDeadZone(width:Float, height:Float):Void
function setBounds(left:Float, top:Float, right:Float, bottom:Float):Void
function clearBounds():Void
function fit(left:Float, top:Float, width:Float, height:Float):Void
function shake(amount:Float):Void
function isInView(x:Float, y:Float, ?margin:Float = 0):Bool
```

- `new`: Creates a camera at the origin, at a zoom of 1. A layer's camera is created with the layer.
- `zoom`: Gets or sets how many design pixels one unit is drawn as, from 0.01 to 100, clamped. 1 by default. 2 draws everything twice as large, about the view's middle.
- `target`: Gets the node followed, or null when the camera isn't following one.
- `followOffset`: Gets the offset of the view's middle from the node followed, in the layer's units. It is read and set in place (`camera.followOffset.set(0, -40)`).
- `followSmoothing`: Gets or sets how many seconds the camera requires to cover most of the distance to the followed node. 0.15 by default. At 0 the camera is moved at once. A negative value is clamped to 0.
- `follow`: Follows a node. Each frame the camera is moved toward the node's drawn position plus `followOffset`, so a node moved in fixed steps is followed without a judder.
  - `target`: The node to follow, or null to stop following.
  - `offsetX`: The view's middle's offset from the node on x, in the layer's units.
  - `offsetY`: The offset on y.

  The camera is moved after the fixed steps and before `update`, so `isInView` and `SceneLayer2d.computeWindowPoint` in `update` read the camera of this frame. When `update` moves the node or the camera, the move is computed again before the frame is drawn, once a frame.

  The first frame after a new target is set places the camera at once. The camera moves by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`. A disposed target ends the follow. The dead zone (`setDeadZone`) and the bounds (`setBounds`) apply to the follow.
- `setDeadZone`: Sets the dead zone: the camera doesn't move while its target stays within this box around the view's middle, and moves to place the target at its edge once the target leaves it. A box of 0 by 0, the default, places the target at the view's middle.
  - `width`: The box's width, in the layer's units. A negative value is clamped to 0.
  - `height`: The box's height, in the layer's units.
- `setBounds`: Sets the bounds the view stays inside, for a map's edges. The view's middle is moved as little as confines the view to them, whether the camera follows a node or the application places it. A view wider or taller than the bounds is centred on them on that axis. The view's turn is ignored: the view's box at the camera's zoom is confined to them.
  - `left`: The bounds' left, in the layer's units.
  - `top`: The bounds' top.
  - `right`: The bounds' right. A value less than `left` is read as `left`.
  - `bottom`: The bounds' bottom. A value less than `top` is read as `top`.
- `clearBounds`: Removes the bounds `setBounds` set. The view then moves anywhere.
- `fit`: Displays a box of the layer whole and in the view's middle, whatever the window's shape. It sets the camera's position to the box's middle and `zoom` to the largest at which the box fits the window's visible area, so the window's longer side displays more of the layer.
  - `left`: The box's left, in the layer's units.
  - `top`: The box's top.
  - `width`: The box's width. A box of 0 or less across or down leaves the zoom unchanged.
  - `height`: The box's height.

  The visible area is read now. After the window is resized (`Window.resized`), the box is shown whole again by calling this again. The camera of a layer that isn't in an entered scene's fits the box into a view of 1 by 1 design pixels.
- `shake`: Shakes the view, as a hit or an explosion does. The shake adds to one in progress, up to 1, and fades by itself over a second at 1. At 1 the view's middle is moved up to 16 design pixels each way each frame, and the moves shrink with the square of what remains. The moves are drawn alone: the camera's position is unchanged.
  - `amount`: How much to shake, from 0 to 1, clamped.

  The moves are random numbers of the camera's own, from a seed fixed for every camera, so a replay shakes the same way. The shake fades by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`.
- `isInView`: Returns whether a point in the layer is in the camera's view, as drawn this frame.
  - `x`: The point's x, in the layer's units.
  - `y`: The point's y.
  - `margin`: Optional. A point this far outside the view is still counted as in view, in the layer's units. 0 by default.
  - returns: True when the point is drawn within the window's visible area, grown by the margin.
