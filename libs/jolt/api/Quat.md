# Quat

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/Quat.hx`](../src/helix/jolt/Quat.hx), `import helix.jolt.Quat;`

Represents Jolt's `Quat`: a rotation. Wraps helix-math's `Quaternion`, whose fields and methods it also has, and is passed as a `Quaternion` without a copy.

_Note that a `Quat` is assigned by reference. An operation accepts an optional `out` that receives the result, and creates a new `Quat` when `out` is omitted._

```haxe
static function sIdentity(?out:Quat):Quat
static function sRotation(inAxis:Vec3, inAngle:Float, ?out:Quat):Quat
static function sFromTo(inFrom:Vec3, inTo:Vec3, ?out:Quat):Quat
static function sEulerAngles(inInput:Vec3, ?out:Quat):Quat
function GetX():Float
function GetY():Float
function GetZ():Float
function GetW():Float
function Set(inX:Float, inY:Float, inZ:Float, inW:Float):Void
function GetEulerAngles(?out:Vec3):Vec3
function MulQuat(inQ:Quat, ?out:Quat):Quat
function MulVec3(inV:Vec3, ?out:Vec3):Vec3
function Normalized(?out:Quat):Quat
function Conjugated(?out:Quat):Quat
function SLERP(inDestination:Quat, inFraction:Float, ?out:Quat):Quat
```

- `sIdentity`: Returns the rotation that doesn't turn anything.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The quaternion.
- `sRotation`: Returns a rotation about an axis.
  - `inAxis`: The axis, of length 1.
  - `inAngle`: The angle, in radians.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The quaternion.
- `sFromTo`: Returns the shortest rotation turning one direction onto another.
  - `inFrom`: The first direction.
  - `inTo`: The second direction.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The quaternion.
- `sEulerAngles`: Returns the rotation of angles about x, then y, then z.
  - `inInput`: The angles, in radians.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The quaternion.
- `GetX`: Returns the x component.
  - returns: The component.
- `GetY`: Returns the y component.
  - returns: The component.
- `GetZ`: Returns the z component.
  - returns: The component.
- `GetW`: Returns the w component.
  - returns: The component.
- `Set`: Sets the four components.
  - `inX`: The x component.
  - `inY`: The y component.
  - `inZ`: The z component.
  - `inW`: The w component.
- `GetEulerAngles`: Returns the angles about x, then y, then z, that produce the rotation.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The angles, in radians.
- `MulQuat`: Returns another rotation followed by this one, as Jolt's `*` does.
  - `inQ`: The rotation applied first.
  - `out`: Optional. The quaternion to populate; a new one when omitted. It may be either quaternion.
  - returns: The product.
- `MulVec3`: Returns a vector turned by the rotation.
  - `inV`: The vector.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be inV.
  - returns: The turned vector.
- `Normalized`: Returns the rotation scaled to a length of 1.
  - `out`: Optional. The quaternion to populate; a new one when omitted. It may be this quaternion.
  - returns: The quaternion.
- `Conjugated`: Returns the opposite rotation.
  - `out`: Optional. The quaternion to populate; a new one when omitted. It may be this quaternion.
  - returns: The quaternion.
- `SLERP`: Returns the rotation a fraction of the way to another, along the sphere.
  - `inDestination`: The rotation at 1.
  - `inFraction`: The fraction, 0 to 1.
  - `out`: Optional. The quaternion to populate; a new one when omitted. It may be either quaternion.
  - returns: The rotation.
