# Camera3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Camera3d.hx`](../src/helix/geometry/Camera3d.hx), `import helix.geometry.Camera3d;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.math.Transform3d;`](../../math/api/Transform3d.md), [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a view of a 3D world: where it is and which way it looks (a `Transform3d`), and how it projects what is in its view.

It is steered by its transform as any object is: `transform.moveForward`, `yaw`, `pitch`, `orbit`, `lookAt`. Its scale is ignored, as a scaled view would stretch what it displays. The projection is perspective unless `orthographic` is set. The aspect, width over height, is passed to each call that projects rather than stored, since it changes with the window.

```haxe
var camera = new Camera3d();
camera.transform.position.set(0, 2, 8);
camera.transform.lookAt(0, 0, 0);
var view = camera.computeViewMatrix(viewScratch);
var projection = camera.computeProjectionMatrix(width / height, projectionScratch);
```

```haxe
function new()
final transform:Transform3d
var orthographic:Bool
var fieldOfView:Float
var orthographicHeight:Float
var near:Float
var far:Float
function copyFrom(other:Camera3d):Camera3d
function computeViewMatrix(?out:Matrix4):Matrix4
function computeProjectionMatrix(aspect:Float, ?out:Matrix4):Matrix4
function computeFrustum(aspect:Float, ?out:Frustum):Frustum
function project(x:Float, y:Float, z:Float, aspect:Float, ?out:Vector3):Vector3
function computeRay(viewX:Float, viewY:Float, aspect:Float, ?out:Ray3d):Ray3d
```

- `new`: Creates a camera at the origin looking down -z.
- `transform`: Gets where it is and which way it looks: down its -z, its +y up.
- `orthographic`: Gets or sets a value indicating whether it projects without perspective, things the same size however far; false until set.
- `fieldOfView`: Gets or sets the field of view, top to bottom, in radians, for a perspective projection; pi / 4 until set.
- `orthographicHeight`: Gets or sets how much it displays top to bottom, in world units, for an orthographic projection; 10 until set.
- `near`: Gets or sets the nearest distance it displays, in world units; 0.1 until set.
- `far`: Gets or sets the farthest distance it displays, in world units; 1000 until set.
- `copyFrom`: Sets this camera to another's transform and projection.
  - `other`: The camera to copy.
  - returns: This camera.
- `computeViewMatrix`: Returns the matrix that transforms the world into the camera's space, its transform undone, its scale ignored.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The view matrix.
- `computeProjectionMatrix`: Returns the matrix that projects the camera's space into GL's clip space (depth -1 to 1), which every helix-platform adapter uses.
  - `aspect`: The view's width over its height.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The projection matrix.
- `computeFrustum`: Returns the volume in the camera's view, to test what is in view before drawing it.
  - `aspect`: The view's width over its height.
  - `out`: Optional. The frustum to write into; a new one when omitted.
  - returns: The frustum, in world units.
- `project`: Returns where a point in the world lands in the view, from -1 to 1 across and up, with its depth.
  - `x`: The point's x, in world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `aspect`: The view's width over its height.
  - `out`: Optional. The vector to write into: x and y from -1 (left, bottom) to 1, z the depth from -1 (near) to 1 (far); a new one when omitted.
  - returns: The point; outside -1 to 1 when it isn't in view.

  A point behind a perspective camera has a depth past 1. One level with its position, which doesn't land anywhere, has infinities or NaN.
- `computeRay`: Returns the ray from the camera through a point of its view, for picking: from the camera's position for a perspective camera, and from the point on its near plane, along its forward, for an orthographic one.
  - `viewX`: The point's x, -1 at the view's left to 1 at its right.
  - `viewY`: Its y, -1 at the bottom to 1 at the top.
  - `aspect`: The view's width over its height.
  - `out`: Optional. Set to the ray.
  - returns: The ray, its direction of length 1.
