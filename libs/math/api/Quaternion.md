# Quaternion

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Quaternion.hx`](../src/helix/math/Quaternion.hx), `import helix.math.Quaternion;`

Represents a rotation in 3 dimensions, as a unit quaternion.

Two rotations blend along the shortest arc (`slerp`), which matrices can't do, so an animation's rotations are stored as these and converted to a matrix to draw. A static `fromX` creates a rotation, and `slerp`, `nlerp` and `compose` create one from others. Each of those, and each operation on a rotation (`append`, `invert`, `normalize`, `transformPoint`, `toMatrix`), writes its result into an optional out, the last argument, and returns it. Without one it creates a new result and this rotation remains unchanged; provided this rotation, it works in place (`q.normalize(q)`). The out may be this rotation or any other argument, and calls chain through what each returns. `set`, `copyFrom` and `makeIdentity` change this rotation and return it. It uses `Trig`, so a rotation is computed identically on every target. Space is right-handed with +y up, as every 3D type here.

```haxe
var turn = Quaternion.fromAxisAngle(0, 1, 0, Math.PI / 2);
var halfway = Quaternion.slerp(from, turn, .5);
var facing = turn.transformPoint(0, 0, -1);
```

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?x:Float, ?y:Float, ?z:Float, ?w:Float}
```

```haxe
static function fromAxisAngle(axisX:Float, axisY:Float, axisZ:Float, radians:Float, ?out:Quaternion):Quaternion
static function fromEuler(pitch:Float, yaw:Float, roll:Float, ?order:EulerOrder = EulerOrder.ZYX, ?out:Quaternion):Quaternion
static function fromLookRotation(forwardX:Float, forwardY:Float, forwardZ:Float, ?upX:Float = 0., ?upY:Float = 1., ?upZ:Float = 0., ?out:Quaternion):Quaternion
static function fromBetween(from:Vector3, to:Vector3, ?out:Quaternion):Quaternion
static function fromRotationMatrix(matrix:Matrix4, ?out:Quaternion):Quaternion
static function slerp(from:Quaternion, to:Quaternion, amount:Float, ?out:Quaternion):Quaternion
static function nlerp(from:Quaternion, to:Quaternion, amount:Float, ?out:Quaternion):Quaternion
static function hermite(from:Quaternion, fromTangent:Quaternion, to:Quaternion, toTangent:Quaternion, amount:Float, ?out:Quaternion):Quaternion
static function compose(first:Quaternion, second:Quaternion, ?out:Quaternion):Quaternion
var x:Float
var y:Float
var z:Float
var w:Float
function set(x:Float, y:Float, z:Float, w:Float):Quaternion
function copyFrom(other:Quaternion):Quaternion
function copy(?out:Quaternion):Quaternion
function makeIdentity():Quaternion
function append(other:Quaternion, ?out:Quaternion):Quaternion
function prepend(other:Quaternion, ?out:Quaternion):Quaternion
function invert(?out:Quaternion):Quaternion
function normalize(?out:Quaternion):Quaternion
function transformPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function toEuler(?order:EulerOrder = EulerOrder.ZYX, ?out:Vector3):Vector3
var angle(get, never):Float
function getAxis(?out:Vector3):Vector3
var length(get, never):Float
function equals(other:Quaternion, ?tolerance:Float = 0.):Bool
function dot(other:Quaternion):Float
function angleTo(other:Quaternion):Float
function rotateToward(target:Quaternion, step:Float, ?out:Quaternion):Quaternion
function toMatrix(?out:Matrix4):Matrix4
```

- `fromAxisAngle`: Returns a turn around an axis.
  - `axisX`: The axis's x; it needn't be of length 1.
  - `axisY`: The axis's y.
  - `axisZ`: The axis's z.
  - `radians`: The angle, counterclockwise looking down the axis toward the origin.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.

  An axis of length 0 produces the identity.
- `fromEuler`: Returns the rotation of three turns around x, y and z, each around the world's axes.
  - `pitch`: The turn around x, in radians.
  - `yaw`: The turn around y, in radians.
  - `roll`: The turn around z, in radians.
  - `order`: Optional. The order the turns are applied in; defaults to `ZYX`: around x, then y, then z.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.
- `fromLookRotation`: Returns the rotation that turns -z to face a direction, +y maintained as near to up as it can be.
  - `forwardX`: The direction to face's x; it needn't be of length 1.
  - `forwardY`: The direction's y.
  - `forwardZ`: The direction's z.
  - `upX`: Optional. Up's x; defaults to 0.
  - `upY`: Optional. Up's y; defaults to 1.
  - `upZ`: Optional. Up's z; defaults to 0.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.

  A direction of length 0 produces the identity; an up along the direction is replaced by another axis.
- `fromBetween`: Returns the shortest turn from one direction to another.
  - `from`: The first direction; it needn't be of length 1.
  - `to`: The second direction.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.

  Opposite directions produce half a turn around an axis square to them. A direction of length 0 produces the identity.
- `fromRotationMatrix`: Returns the rotation of a matrix that is a rotation alone.
  - `matrix`: The rotation matrix: its three axes of length 1 and square to one another.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.

  A matrix with a scale or a shear produces a quaternion that isn't a rotation. See `Matrix4.getRotation` for a matrix with a scale.
- `slerp`: Returns the rotation part way from one rotation to another along the shortest arc, at an even speed (slerp).
  - `from`: The rotation at 0.
  - `to`: The rotation at 1.
  - `amount`: How far, 0 to 1; outside it the turn proceeds past either end.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be from or to.
  - returns: The rotation.
- `nlerp`: Returns the rotation part way from one rotation to another along the shortest arc, faster than `slerp` but at an uneven speed (nlerp).
  - `from`: The rotation at 0.
  - `to`: The rotation at 1.
  - `amount`: How far, 0 to 1.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be from or to.
  - returns: The rotation.
- `hermite`: Returns the rotation on a curve from one rotation to another, the curve departing and arriving along two tangents (a cubic Hermite curve, as glTF's CUBICSPLINE animation uses).
  - `from`: The rotation at 0.
  - `fromTangent`: The tangent departing `from`, four numbers stored in a quaternion.
  - `to`: The rotation at 1.
  - `toTangent`: The tangent arriving at `to`, four numbers stored in a quaternion.
  - `amount`: How far along, 0 to 1.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be any of the four.
  - returns: The rotation, of length 1.
- `compose`: Returns one rotation followed by another.
  - `first`: The rotation applied first.
  - `second`: The rotation applied after it.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be first or second.
  - returns: The rotation.
- `x`: Gets or sets the quaternion's x, the axis's x scaled by the sine of half the angle.
- `y`: Gets or sets the quaternion's y.
- `z`: Gets or sets the quaternion's z.
- `w`: Gets or sets the quaternion's w, the cosine of half the angle.
- `set`: Sets the quaternion's four numbers, as they are; `normalize` converts them to a rotation if they aren't one.
  - `x`: The x.
  - `y`: The y.
  - `z`: The z.
  - `w`: The w.
  - returns: This rotation.
- `copyFrom`: Sets this rotation to another's.
  - `other`: The rotation to copy.
  - returns: This rotation.
- `copy`: Returns a separate rotation with this one's quaternion.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The copy.
- `makeIdentity`: Sets this to the rotation that doesn't turn anything.
  - returns: This rotation.
- `append`: Returns this rotation followed by another.
  - `other`: The rotation applied after this one.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be this rotation or the other.
  - returns: The rotation.
- `prepend`: Returns another rotation followed by this one.
  - `other`: The rotation applied before this one.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be this rotation or the other.
  - returns: The rotation.
- `invert`: Returns the rotation that undoes this one.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be this rotation.
  - returns: The inverse.
- `normalize`: Returns the quaternion scaled to length 1, so it is a rotation again after numbers set by hand or many compositions.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be this rotation.
  - returns: The rotation.

  A quaternion of length 0 produces the identity.
- `transformPoint`: Returns a point turned by this rotation.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The turned point.
- `toEuler`: Returns the turns around x, y and z that `fromEuler` would create this rotation from, in an order.
  - `order`: Optional. The order the turns are applied in; defaults to `ZYX`: around x, then y, then z.
  - `out`: Optional. The vector to write into: pitch in x, yaw in y, roll in z, in radians; a new one when omitted.
  - returns: The angles.

  The turn applied second is from -pi / 2 to pi / 2, and the other two are from -pi to pi. Where the second turn is a quarter turn either way, the first and the last turn around the same axis: the last is 0 and the first contains the whole turn.
- `angle`: Gets the angle this rotation turns by, around whatever axis, in radians, 0 to pi.
- `getAxis`: Returns the axis this rotation turns around. `angle` is the angle of the turn around the axis.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The axis, of length 1; the x axis for a rotation that doesn't turn anything.
- `length`: Gets this quaternion's length, 1 for a rotation.
- `equals`: Returns whether this rotation and another turn the same way, within a tolerance on each of the quaternion's four numbers.
  - `other`: The other rotation.
  - `tolerance`: Optional. The most each number may differ by, multiplied by the larger number's size when that size is over 1; defaults to 0, exactly equal.
  - returns: True when they are the same rotation.

  A quaternion and its negative are the same rotation.
- `dot`: Returns this quaternion's dot product with another: 1 or -1 for the same rotation, 0 for rotations half a turn apart.
  - `other`: The other rotation.
  - returns: The dot product.
- `angleTo`: Returns the angle between this rotation and another, in radians: how far one turns to become the other, the short way round.
  - `other`: The other rotation.
  - returns: The angle, 0 to pi.
- `rotateToward`: Returns this rotation turned toward a target by at most a step, the short way round.
  - `target`: The rotation to turn toward.
  - `step`: The most to turn by, in radians.
  - `out`: Optional. The rotation to populate; a new one when omitted. It may be this rotation or the target.
  - returns: The turned rotation.

  The rotation reaches the target exactly. With a step of 0 or less, the rotation remains as it is.

  ```haxe
  turret.rotation.rotateToward(aim, turnSpeed * dt, turret.rotation);
  ```
- `toMatrix`: Returns the rotation as a matrix.
  - `out`: Optional. The matrix to write into; a new one when omitted.
  - returns: The matrix.
