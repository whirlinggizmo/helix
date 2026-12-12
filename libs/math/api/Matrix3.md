# Matrix3

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Matrix3.hx`](../src/helix/math/Matrix3.hx), `import helix.math.Matrix3;`

Represents a 2D affine matrix: moving, turning, scaling and shearing points in 2 dimensions.

It is the 3 x 3 matrix whose last row is 0, 0, 1, stored as its six other numbers as a canvas's `setTransform` and Flash's `Matrix` store them: a point (x, y) maps to (a x + c y + tx, b x + d y + ty). Its operations follow helix-math's out rule: each writes into an optional out, last, and returns it; omitted, it creates a new matrix; provided the matrix itself, it works in place. Rotations use `Trig`, so a matrix is computed identically on every target. Angles are radians, a positive one turning from +x toward +y, clockwise on screen where y grows downward.

```haxe
var model = Matrix3.fromScale(2, 2);
model.appendRotation(angle, model).appendTranslation(x, y, model);
var onScreen = model.transformPoint(0, 0);
```

```haxe
function new()
static function fromTranslation(x:Float, y:Float, ?out:Matrix3):Matrix3
static function fromScale(x:Float, y:Float, ?out:Matrix3):Matrix3
static function fromRotation(radians:Float, ?out:Matrix3):Matrix3
static function compose(first:Matrix3, second:Matrix3, ?out:Matrix3):Matrix3
var a:Float
var b:Float
var c:Float
var d:Float
var tx:Float
var ty:Float
function set(a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float):Matrix3
function copyFrom(other:Matrix3):Matrix3
function makeIdentity():Matrix3
function append(other:Matrix3, ?out:Matrix3):Matrix3
function prepend(other:Matrix3, ?out:Matrix3):Matrix3
function appendTranslation(x:Float, y:Float, ?out:Matrix3):Matrix3
function appendScale(x:Float, y:Float, ?out:Matrix3):Matrix3
function appendRotation(radians:Float, ?out:Matrix3):Matrix3
function invert(?out:Matrix3):Null<Matrix3>
function transformPoint(x:Float, y:Float, ?out:Vector2):Vector2
function transformDirection(x:Float, y:Float, ?out:Vector2):Vector2
function toMatrix4(?out:Matrix4):Matrix4
```

- `new`: Creates the identity matrix.
- `fromTranslation`: Returns a matrix that moves points.
  - `x`: How far along x.
  - `y`: How far along y.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
- `fromScale`: Returns a matrix that scales points from the origin.
  - `x`: The scale along x.
  - `y`: The scale along y.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
- `fromRotation`: Returns a matrix that turns points around the origin.
  - `radians`: The angle; more than 0 turns from +x toward +y.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
- `compose`: Returns one matrix followed by another.
  - `first`: The matrix applied first.
  - `second`: The matrix applied after it.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.

  Either may be the out.
- `a`: Gets or sets how x scales x: the top left.
- `b`: Gets or sets how x moves y.
- `c`: Gets or sets how y moves x.
- `d`: Gets or sets how y scales y.
- `tx`: Gets or sets the translation's x.
- `ty`: Gets or sets the translation's y.
- `set`: Sets the six numbers.
  - `a`: How x scales x.
  - `b`: How x moves y.
  - `c`: How y moves x.
  - `d`: How y scales y.
  - `tx`: The translation's x.
  - `ty`: The translation's y.
  - returns: This matrix.
- `copyFrom`: Sets this matrix to another's numbers.
  - `other`: The matrix to copy.
  - returns: This matrix.
- `makeIdentity`: Sets this to the identity.
  - returns: This matrix.
- `append`: Returns this matrix followed by another.
  - `other`: The matrix applied after this one.
  - `out`: Optional. The matrix to write into, which may be this one or other; a new one when omitted.
  - returns: The matrix.
- `prepend`: Returns another matrix followed by this one.
  - `other`: The matrix applied before this one.
  - `out`: Optional. The matrix to write into, which may be this one or other; a new one when omitted.
  - returns: The matrix.
- `appendTranslation`: Returns this matrix followed by a move.
  - `x`: How far along x.
  - `y`: How far along y.
  - `out`: Optional. The matrix to write into, which may be this one; a new one when omitted.
  - returns: The matrix.
- `appendScale`: Returns this matrix followed by a scale from the origin.
  - `x`: The scale along x.
  - `y`: The scale along y.
  - `out`: Optional. The matrix to write into, which may be this one; a new one when omitted.
  - returns: The matrix.
- `appendRotation`: Returns this matrix followed by a turn around the origin.
  - `radians`: The angle; more than 0 turns from +x toward +y.
  - `out`: Optional. The matrix to write into, which may be this one; a new one when omitted.
  - returns: The matrix.
- `invert`: Returns the matrix that undoes this one.
  - `out`: Optional. The matrix to write into, which may be this one; a new one when omitted.
  - returns: The inverse, or null when there isn't one (a matrix that flattens points onto a line), the out unchanged.
- `transformPoint`: Returns a point moved by this matrix.
  - `x`: The point's x.
  - `y`: The point's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The point.
- `transformDirection`: Returns a direction turned and scaled by this matrix, its translation ignored.
  - `x`: The direction's x.
  - `y`: The direction's y.
  - `out`: Optional. The vector to write into; a new one when omitted.
  - returns: The direction.
- `toMatrix4`: Returns the matrix as a 4 x 4 one acting on x and y alone, as a shader accepts a 2D view.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
