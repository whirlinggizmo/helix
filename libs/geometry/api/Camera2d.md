# Camera2d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Camera2d.hx`](../src/helix/geometry/Camera2d.hx), `import helix.geometry.Camera2d;`
Types of other libraries it names: [`import helix.math.Matrix3;`](../../math/api/Matrix3.md), [`import helix.math.Transform2d;`](../../math/api/Transform2d.md), [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Represents a view of a 2D world: where it looks and how it is turned (a `Transform2d`), how near it is, and where in the view the point it looks at appears.

It is steered by its transform as any object is: `transform.moveForward`, `rotate`, `lookAt`. Turning it turns the world the other way in the view. Its transform's scale is ignored; `zoom` sizes what it displays. A view is measured in view units from its top left, y downward: the screen's pixels when it is drawn to the screen. The view matrix and the conversions use `Trig`, so they are computed identically on every target, and `worldToView` and `viewToWorld` pass through the view matrix, so a point selected is where it was drawn.

raylib's `Camera2d` is one whose position is raylib's target, whose rotation is raylib's in radians and negated (raylib's turns the world, this one turns itself), and whose zoom and offset are raylib's.

```haxe
var camera = new Camera2d();
camera.offset.set(width / 2, height / 2);
camera.transform.position.copyFrom(player.position);
camera.zoom = 2;
var view = camera.computeViewMatrix(viewScratch);
var shown = camera.computeBounds(width, height, boundsScratch);
var pointed = camera.viewToWorld(mouseX, mouseY, pointerScratch);
```

```haxe
function new()
final transform:Transform2d
var zoom:Float
final offset:Vector2
function copyFrom(other:Camera2d):Camera2d
function computeViewMatrix(?out:Matrix3):Matrix3
function worldToView(x:Float, y:Float, ?out:Vector2):Vector2
function viewToWorld(x:Float, y:Float, ?out:Vector2):Null<Vector2>
function computeBounds(viewWidth:Float, viewHeight:Float, ?out:Aabb2d):Aabb2d
```

- `new`: Creates a camera at the origin, unturned, at zoom 1, its position appearing at the view's top left.
- `transform`: Gets where it looks, in world units, and how it is turned, in radians; its scale is ignored.
- `zoom`: Gets or sets how near it is: 1 until set. More than 1 displays less of the world, larger; less than 0 displays it turned half round. At 0 it doesn't display anything, and a point in the view doesn't have a place in the world (`viewToWorld`).
- `offset`: Gets where in the view its position appears, in view units from the view's top left; the top left until changed. Half the view's size centers it.
- `copyFrom`: Sets this camera to another's transform, zoom and offset.
  - `other`: The camera to copy.
  - returns: This camera.
- `computeViewMatrix`: Returns the matrix that transforms the world into the view: it moves the position to the origin, turns the world back by the rotation, scales it by the zoom, and moves it to the offset.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The view matrix, from world units to view units.
- `worldToView`: Returns where a point in the world appears in the view.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point, in view units.
- `viewToWorld`: Returns where in the world a point in the view is, as a pointer selects.
  - `x`: The point's x, in view units.
  - `y`: The point's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point, in world units; null at zoom 0, where it doesn't have one, the out unchanged.
- `computeBounds`: Returns the part of the world in a view of a size, to skip what is outside it before drawing.
  - `viewWidth`: The view's width, in view units.
  - `viewHeight`: The view's height.
  - `out`: Optional. The box to write into; a new one when omitted.
  - returns: The box, in world units; empty at zoom 0, where the camera doesn't display anything.

  When the camera is turned, the box is the axis-aligned one that contains the turned view, so it contains a little more than is displayed.
