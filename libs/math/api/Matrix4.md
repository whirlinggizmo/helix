# Matrix4

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Matrix4.hx`](../src/helix/math/Matrix4.hx), `import helix.math.Matrix4;`

Represents a 4 x 4 matrix transforming points in 3 dimensions: moving, turning, scaling and projecting them.

It acts on column vectors, and its 16 numbers are `m0` to `m15` by columns, as GPUs read them: row r of column c is number c * 4 + r, and the translation is `m12`, `m13` and `m14`. `toArray` returns the 16 numbers a shader reads. A static `fromX` creates a matrix of one kind, and `compose` one transform followed by another. Each of those, and each operation on a matrix (`append`, `invert`, `transpose`, `transformPoint`), writes its result into an optional out, the last argument, and returns it. Without one it creates a new result and this matrix remains unchanged; with this matrix as the out, it works in place (`m.transpose(m)`). The out may be this matrix or any other argument, and these calls don't allocate when provided one, so a caller can reuse one matrix every frame and chain calls through what each returns. `makeIdentity` and `copyFrom` change this matrix and return it. Rotations use `Trig`, so a matrix is computed identically on every target. The formulas are raymath's (raylib 5.5, zlib, `vendor/raylib/LICENSE`).

```haxe
var model = Matrix4.fromScale(2, 2, 2);
model.appendRotation(0, 1, 0, angle, model).appendTranslation(x, 0, z, model);
var mvp = Matrix4.compose(model, view).append(projection);
```

```haxe
function new()
static function fromArray(values:Array<Float>, ?offset:Int = 0, ?out:Matrix4):Matrix4
static function fromTranslation(x:Float, y:Float, z:Float, ?out:Matrix4):Matrix4
static function fromScale(x:Float, y:Float, z:Float, ?out:Matrix4):Matrix4
static function fromRotation(axisX:Float, axisY:Float, axisZ:Float, radians:Float, ?out:Matrix4):Matrix4
static function fromQuaternion(x:Float, y:Float, z:Float, w:Float, ?out:Matrix4):Matrix4
static function fromEuler(pitch:Float, yaw:Float, roll:Float, ?order:EulerOrder = EulerOrder.ZYX, ?out:Matrix4):Matrix4
static function fromLookAt(eyeX:Float, eyeY:Float, eyeZ:Float, targetX:Float, targetY:Float, targetZ:Float, upX:Float, upY:Float, upZ:Float, ?out:Matrix4):Matrix4
static function fromPerspective(fovY:Float, aspect:Float, near:Float, far:Float, ?out:Matrix4):Matrix4
static function fromOrthographic(left:Float, right:Float, bottom:Float, top:Float, near:Float, far:Float, ?out:Matrix4):Matrix4
static function fromFrustum(left:Float, right:Float, bottom:Float, top:Float, near:Float, far:Float, ?out:Matrix4):Matrix4
static function compose(first:Matrix4, second:Matrix4, ?out:Matrix4):Matrix4
var m0(get, set):Float
var m1(get, set):Float
var m2(get, set):Float
var m3(get, set):Float
var m4(get, set):Float
var m5(get, set):Float
var m6(get, set):Float
var m7(get, set):Float
var m8(get, set):Float
var m9(get, set):Float
var m10(get, set):Float
var m11(get, set):Float
var m12(get, set):Float
var m13(get, set):Float
var m14(get, set):Float
var m15(get, set):Float
var determinant(get, never):Float
var trace(get, never):Float
function makeIdentity():Matrix4
function copyFrom(other:Matrix4):Matrix4
function append(other:Matrix4, ?out:Matrix4):Matrix4
function prepend(other:Matrix4, ?out:Matrix4):Matrix4
function appendTranslation(x:Float, y:Float, z:Float, ?out:Matrix4):Matrix4
function appendScale(x:Float, y:Float, z:Float, ?out:Matrix4):Matrix4
function appendRotation(axisX:Float, axisY:Float, axisZ:Float, radians:Float, ?out:Matrix4):Matrix4
function invert(?out:Matrix4):Null<Matrix4>
function transpose(?out:Matrix4):Matrix4
function add(other:Matrix4, ?out:Matrix4):Matrix4
function subtract(other:Matrix4, ?out:Matrix4):Matrix4
function transformPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function transformDirection(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function projectPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function toArray(?out:Array<Float>, ?offset:Int = 0):Array<Float>
function getTranslation(?out:Vector3):Vector3
function getRotation(?out:Quaternion):Quaternion
function getScale(?out:Vector3):Vector3
function decompose(translation:Vector3, rotation:Quaternion, scale:Vector3):Void
```

- `new`: Creates the identity matrix.
- `fromArray`: Returns the matrix of 16 numbers of an array, by columns.
  - `values`: The array.
  - `offset`: Optional. Where in the array the first of the 16 numbers is; defaults to 0.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromTranslation`: Returns a translation.
  - `x`: Along x.
  - `y`: Along y.
  - `z`: Along z.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromScale`: Returns a scale.
  - `x`: Along x.
  - `y`: Along y.
  - `z`: Along z.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromRotation`: Returns a rotation about an axis, which needn't be of length 1.
  - `axisX`: The axis's x.
  - `axisY`: Its y.
  - `axisZ`: Its z.
  - `radians`: The angle, counterclockwise looking down the axis toward its origin.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromQuaternion`: Returns the rotation a quaternion (x, y, z, w) describes.
  - `x`: The quaternion's x.
  - `y`: Its y.
  - `z`: Its z.
  - `w`: Its w.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromEuler`: Returns the rotation of three turns around x, y and z, each around the world's axes. `Quaternion.fromEuler` returns the same rotation as a quaternion.
  - `pitch`: The turn around x, in radians.
  - `yaw`: The turn around y, in radians.
  - `roll`: The turn around z, in radians.
  - `order`: Optional. The order the turns are applied in; defaults to `ZYX`: around x, then y, then z.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromLookAt`: Returns a view from an eye looking at a target.
  - `eyeX`: Where it looks from.
  - `eyeY`: Where it looks from.
  - `eyeZ`: Where it looks from.
  - `targetX`: What it looks at.
  - `targetY`: What it looks at.
  - `targetZ`: What it looks at.
  - `upX`: Up.
  - `upY`: Up.
  - `upZ`: Up.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromPerspective`: Returns a perspective projection into GL's clip space (depth -1 to 1), which every helix-platform adapter uses.
  - `fovY`: The field of view, top to bottom, in radians.
  - `aspect`: Width over height.
  - `near`: The near plane's distance.
  - `far`: The far plane's distance.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromOrthographic`: Returns an orthographic projection into GL's clip space (depth -1 to 1), which every helix-platform adapter uses.
  - `left`: The left edge.
  - `right`: The right edge.
  - `bottom`: The bottom edge.
  - `top`: The top edge.
  - `near`: The near plane's distance.
  - `far`: The far plane's distance.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `fromFrustum`: Returns a perspective projection into GL's clip space (depth -1 to 1) by its near plane's edges, which may be off center.
  - `left`: The near plane's left edge.
  - `right`: Its right edge.
  - `bottom`: Its bottom edge.
  - `top`: Its top edge.
  - `near`: The near plane's distance.
  - `far`: The far plane's distance.
  - `out`: Optional. The matrix to populate; a new one when omitted.
  - returns: The matrix.
- `compose`: Returns one transform followed by another.
  - `first`: The transform applied first.
  - `second`: The transform applied after it.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be first or second.
  - returns: The matrix.
- `m0`: Gets or sets the number in row 0 of column 0.
- `m1`: Gets or sets the number in row 1 of column 0.
- `m2`: Gets or sets the number in row 2 of column 0.
- `m3`: Gets or sets the number in row 3 of column 0.
- `m4`: Gets or sets the number in row 0 of column 1.
- `m5`: Gets or sets the number in row 1 of column 1.
- `m6`: Gets or sets the number in row 2 of column 1.
- `m7`: Gets or sets the number in row 3 of column 1.
- `m8`: Gets or sets the number in row 0 of column 2.
- `m9`: Gets or sets the number in row 1 of column 2.
- `m10`: Gets or sets the number in row 2 of column 2.
- `m11`: Gets or sets the number in row 3 of column 2.
- `m12`: Gets or sets the number in row 0 of column 3: the translation's x.
- `m13`: Gets or sets the number in row 1 of column 3: the translation's y.
- `m14`: Gets or sets the number in row 2 of column 3: the translation's z.
- `m15`: Gets or sets the number in row 3 of column 3.
- `determinant`: Gets this matrix's determinant: 0 when the matrix doesn't have an inverse.
- `trace`: Gets this matrix's trace: the sum of the four numbers on its diagonal.
- `makeIdentity`: Sets this matrix to the identity.
  - returns: This matrix.
- `copyFrom`: Sets this to another matrix's values.
  - `other`: The matrix to copy.
  - returns: This matrix.
- `append`: Returns this transform followed by another.
  - `other`: The transform applied after this one.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix or the other.
  - returns: The matrix.
- `prepend`: Returns another transform followed by this one.
  - `other`: The transform applied before this one.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix or the other.
  - returns: The matrix.
- `appendTranslation`: Returns this transform followed by a translation.
  - `x`: Along x.
  - `y`: Along y.
  - `z`: Along z.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix.
  - returns: The matrix.
- `appendScale`: Returns this transform followed by a scale.
  - `x`: Along x.
  - `y`: Along y.
  - `z`: Along z.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix.
  - returns: The matrix.
- `appendRotation`: Returns this transform followed by a rotation about an axis.
  - `axisX`: The axis's x.
  - `axisY`: Its y.
  - `axisZ`: Its z.
  - `radians`: The angle, counterclockwise looking down the axis toward its origin.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix.
  - returns: The matrix.
- `invert`: Returns the inverse of this matrix: the transform that undoes it.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix.
  - returns: The inverse, or null when this matrix doesn't have an inverse, out then remaining unchanged and a matrix not created.
- `transpose`: Returns this matrix transposed: its rows as columns.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix.
  - returns: The transpose.
- `add`: Returns this matrix plus another, number by number.
  - `other`: The matrix to add.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix or the other.
  - returns: The sum.
- `subtract`: Returns this matrix less another, number by number.
  - `other`: The matrix to subtract.
  - `out`: Optional. The matrix to populate; a new one when omitted. It may be this matrix or the other.
  - returns: The difference.
- `transformPoint`: Computes where a point is mapped, translation included.
  - `x`: The point's x.
  - `y`: Its y.
  - `z`: Its z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point.
- `transformDirection`: Computes where a direction is mapped, translation omitted.
  - `x`: The direction's x.
  - `y`: Its y.
  - `z`: Its z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The direction.
- `projectPoint`: Computes where a point is mapped through a projection: transformed, then divided by the w the matrix produces for the point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point.
- `toArray`: Returns the matrix's 16 numbers as an array, by columns, as a shader reads them.
  - `out`: Optional. The array to populate; a new one when omitted.
  - `offset`: Optional. Where in the array the first of the 16 numbers is placed; defaults to 0.
  - returns: The array.
- `getTranslation`: Returns the matrix's translation.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The translation.
- `getRotation`: Returns the matrix's rotation, its scale and translation omitted.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.

  A matrix that mirrors is treated as mirrored along x, so the way it faces and its up are preserved. See `decompose` for a matrix that shears.
- `getScale`: Returns the matrix's scale: the lengths of its x, y and z axes.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The scale along x, y and z.

  A matrix that mirrors produces an x scale less than 0. See `decompose` for a matrix that shears.
- `decompose`: Decomposes this transform into a translation, a rotation and a scale.
  - `translation`: Filled with the translation.
  - `rotation`: Filled with the rotation.
  - `scale`: Filled with the scale along x, y and z.

  A matrix that shears produces the nearest rotation (its polar decomposition's) and the scale along that rotation's axes, the shear lost. One that mirrors produces an x scale less than 0, so the way it faces and its up are preserved.
