# Transform2d

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Transform2d.hx`](../src/helix/math/Transform2d.hx), `import helix.math.Transform2d;`

Represents where an object is in 2 dimensions, which way it faces, and how large it is: a position, a rotation and a scale.

It faces along its own +x, so a rotation of 0 faces +x and a positive one turns toward +y, clockwise on screen where y grows downward. Moving and turning are along and around its own axes unless a method states otherwise, so a sprite, a turret or a 2D camera is steered the same way. The matrix that draws it scales, then rotates, then moves (`toMatrix`); a child's is its own composed with its parent's (`Matrix3.compose`). It uses `Trig`, so a transform is computed identically on every target.

```haxe
var ship = new Transform2d();
ship.position.set(100, 50);
ship.lookAt(mouseX, mouseY);
ship.moveForward(speed * dt);
var model = ship.toMatrix(scratch);
```

```haxe
function new()
static function fromMatrix(matrix:Matrix3, ?out:Transform2d):Transform2d
final position:Vector2
var rotation:Float
final scale:Vector2
function copyFrom(other:Transform2d):Transform2d
function makeIdentity():Transform2d
function computeForward(?out:Vector2):Vector2
function computeRight(?out:Vector2):Vector2
function moveForward(distance:Float):Transform2d
function moveRight(distance:Float):Transform2d
function moveToward(x:Float, y:Float, distance:Float, ?nearest:Float = .001):Transform2d
function rotate(radians:Float):Transform2d
function lookAt(x:Float, y:Float):Transform2d
function rotateToward(x:Float, y:Float, step:Float):Transform2d
function orbit(x:Float, y:Float, radians:Float):Transform2d
function transformPoint(x:Float, y:Float, ?out:Vector2):Vector2
function toMatrix(?out:Matrix3):Matrix3
```

- `new`: Creates a transform at the origin, facing +x, at scale 1.
- `fromMatrix`: Returns the transform a matrix places, scales and turns by.
  - `matrix`: The matrix.
  - `out`: Optional. The transform to write into; a new one when omitted.
  - returns: The transform.

  Its rotation and x scale are the matrix's x axis's, and its y scale what the y axis reaches across it, so a matrix that shears loses the shear, and one that mirrors produces a y scale less than 0.
- `position`: Gets the position, in its parent's units; the origin until changed.
- `rotation`: Gets or sets the rotation in radians; 0, facing +x, until set.
- `scale`: Gets the scale along its own axes; 1 on each until changed.
- `copyFrom`: Sets this transform to another's position, rotation and scale.
  - `other`: The transform to copy.
  - returns: This transform.
- `makeIdentity`: Resets it to the origin, facing +x, at scale 1.
  - returns: This transform.
- `computeForward`: Returns the direction it faces, of length 1.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The direction.
- `computeRight`: Returns its right, a quarter turn from forward toward +y, of length 1.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The direction.
- `moveForward`: Moves it along the way it faces.
  - `distance`: How far, in its parent's units; less than 0 moves it back.
  - returns: This transform.
- `moveRight`: Moves it to its right.
  - `distance`: How far, in its parent's units; less than 0 moves it left.
  - returns: This transform.
- `moveToward`: Moves it toward a point or away from it, along the line between them.
  - `x`: The point's x.
  - `y`: The point's y.
  - `distance`: How far nearer, in its parent's units; less than 0 moves it away.
  - `nearest`: Optional. The least distance it maintains from the point; defaults to 0.001.
  - returns: This transform.

  It stops short of the point rather than passing through it.
- `rotate`: Turns it.
  - `radians`: The angle; more than 0 turns from +x toward +y.
  - returns: This transform.
- `lookAt`: Turns it to face a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - returns: This transform.

  With a point at its position, the transform remains as it is.
- `rotateToward`: Turns it toward facing a point by at most a step, the short way round, as a turret follows what it aims at.
  - `x`: The point's x.
  - `y`: The point's y.
  - `step`: The most to turn by, in radians.
  - returns: This transform.

  It faces the point exactly once within a step of facing the point. With a point at its position, or a step of 0 or less, the transform remains as it is.
- `orbit`: Swings it around a point: its position and its rotation both, so whatever faced the point still does.
  - `x`: The point's x.
  - `y`: The point's y.
  - `radians`: The swing; more than 0 swings it from +x toward +y.
  - returns: This transform.
- `transformPoint`: Returns a point in its own space converted to its parent's: scaled, rotated, then moved.
  - `x`: The point's x, in its own units.
  - `y`: The point's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point, in its parent's units.
- `toMatrix`: Returns the matrix that scales, rotates and then moves, to draw it with.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
