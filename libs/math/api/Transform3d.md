# Transform3d

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Transform3d.hx`](../src/helix/math/Transform3d.hx), `import helix.math.Transform3d;`

Represents where an object is in 3 dimensions, which way it faces, and how large it is: a position, a rotation and a scale.

Its own axes are its rotation's: -z is forward, +x right and +y up, as a camera looks down -z. Moving and turning are along and around those axes unless a method states otherwise, so a ship, a turret or a camera is steered the same way. The matrix that draws it scales, then rotates, then moves (`toMatrix`); a child's is its own composed with its parent's (`Matrix4.compose`). It uses `Trig`, so a transform is computed identically on every target.

```haxe
var ship = new Transform3d();
ship.position.set(0, 0, 10);
ship.lookAt(0, 0, 0);
ship.yaw(turnSpeed * dt);
ship.moveForward(speed * dt);
var model = ship.toMatrix(scratch);
```

```haxe
function new()
static function fromMatrix(matrix:Matrix4, ?out:Transform3d):Transform3d
final position:Vector3
final rotation:Quaternion
final scale:Vector3
function copyFrom(other:Transform3d):Transform3d
function makeIdentity():Transform3d
function computeForward(?out:Vector3):Vector3
function computeRight(?out:Vector3):Vector3
function computeUp(?out:Vector3):Vector3
function moveForward(distance:Float, ?inWorldPlane:Bool = false):Transform3d
function moveRight(distance:Float, ?inWorldPlane:Bool = false):Transform3d
function moveUp(distance:Float):Transform3d
function moveToward(x:Float, y:Float, z:Float, distance:Float, ?nearest:Float = .001):Transform3d
function yaw(radians:Float):Transform3d
function pitch(radians:Float, ?lock:Bool = false):Transform3d
function roll(radians:Float):Transform3d
function lookAt(x:Float, y:Float, z:Float, ?upX:Float = 0., ?upY:Float = 1., ?upZ:Float = 0.):Transform3d
function rotateToward(x:Float, y:Float, z:Float, step:Float, ?upX:Float = 0., ?upY:Float = 1., ?upZ:Float = 0.):Transform3d
function orbit(x:Float, y:Float, z:Float, yaw:Float, pitch:Float, ?lock:Bool = false):Transform3d
function transformPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function toMatrix(?out:Matrix4):Matrix4
```

- `new`: Creates a transform at the origin, facing -z, at scale 1.
- `fromMatrix`: Returns the transform of a matrix: its position, rotation and scale.
  - `matrix`: The matrix.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.

  A matrix that shears produces the nearest rotation (its polar decomposition's) and the scale along that rotation's axes, the shear lost. One that mirrors produces an x scale less than 0, so the way it faces and its up are preserved.
- `position`: Gets the position, in its parent's units; the origin until changed.
- `rotation`: Gets the rotation; the identity until changed.
- `scale`: Gets the scale along its own axes; 1 on each until changed.
- `copyFrom`: Sets this transform to another's position, rotation and scale.
  - `other`: The transform to copy.
  - returns: This transform.
- `makeIdentity`: Resets it to the origin, facing -z, at scale 1.
  - returns: This transform.
- `computeForward`: Returns the direction it faces, its -z, of length 1.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The direction.
- `computeRight`: Returns its right, its +x, of length 1.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The direction.
- `computeUp`: Returns its up, its +y, of length 1.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The direction.
- `moveForward`: Moves it along the way it faces.
  - `distance`: How far, in its parent's units; less than 0 moves it back.
  - `inWorldPlane`: Optional. True to move along the ground, its forward with the height removed, as a walking camera does; defaults to false.
  - returns: This transform.
- `moveRight`: Moves it to its right.
  - `distance`: How far, in its parent's units; less than 0 moves it left.
  - `inWorldPlane`: Optional. True to move along the ground, its right with the height removed; defaults to false.
  - returns: This transform.
- `moveUp`: Moves it along its up.
  - `distance`: How far, in its parent's units; less than 0 moves it down.
  - returns: This transform.
- `moveToward`: Moves it toward a point or away from it, along the line between them, as a camera zooms on what it orbits.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `distance`: How far nearer, in its parent's units; less than 0 moves it away.
  - `nearest`: Optional. The least distance it maintains from the point; defaults to 0.001.
  - returns: This transform.

  It stops short of the point rather than passing through it.
- `yaw`: Turns it left or right, around its own up.
  - `radians`: The angle; more than 0 turns it left.
  - returns: This transform.
- `pitch`: Turns it to face higher or lower, around its own right.
  - `radians`: The angle; more than 0 faces it higher.
  - `lock`: Optional. True to stop 0.001 radians short of facing straight up or down, the world's +y or -y, as a camera's look stops, so it never turns over; defaults to false. Already past that, it turns only back toward level.
  - returns: This transform.
- `roll`: Tilts it around the way it faces.
  - `radians`: The angle; more than 0 tilts it to the right.
  - returns: This transform.
- `lookAt`: Turns it to face a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `upX`: Optional. Which way up it is maintained, x; defaults to 0.
  - `upY`: Optional. Up's y; defaults to 1.
  - `upZ`: Optional. Up's z; defaults to 0.
  - returns: This transform.

  With a point at its position, the transform remains as it is.
- `rotateToward`: Turns it toward facing a point by at most a step, the short way round, as a turret follows what it aims at.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `step`: The most to turn by, in radians.
  - `upX`: Optional. Which way up it is maintained once it faces the point, x; defaults to 0.
  - `upY`: Optional. Up's y; defaults to 1.
  - `upZ`: Optional. Up's z; defaults to 0.
  - returns: This transform.

  It faces the point exactly once within a step of facing the point. With a point at its position, or a step of 0 or less, the transform remains as it is.
- `orbit`: Swings it around a point: its position and its rotation both, so whatever faced the point still does, as an orbiting camera moves.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `yaw`: The swing left or right, in radians; more than 0 turns it to the left, as `yaw` does, which moves it to its right around the point: counterclockwise viewed from above.
  - `pitch`: The swing up or down, in radians; more than 0 swings it upward.
  - `lock`: Optional. True to stop 0.001 radians short of straight above or below the point, along the world's +y or -y, so it never turns over; defaults to false.
  - returns: This transform.

  The yaw is around the world's up; the pitch around its own right.
- `transformPoint`: Returns a point in its own space converted to its parent's: scaled, rotated, then moved.
  - `x`: The point's x, in its own units.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point, in its parent's units.
- `toMatrix`: Returns the matrix that scales, rotates and then moves, to draw it with.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
