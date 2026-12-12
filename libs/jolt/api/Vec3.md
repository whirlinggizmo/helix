# Vec3

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/Vec3.hx`](../src/helix/jolt/Vec3.hx), `import helix.jolt.Vec3;`

Represents Jolt's `Vec3`: a direction, a velocity or a size. Wraps helix-math's `Vector3`, whose fields and methods it also has, and is passed as a `Vector3` without a copy.

Jolt reads each component as a 32-bit float, so a value set here is rounded to the nearest 32-bit float as Jolt reads it.

_Note that a `Vec3` is assigned by reference. An operation accepts an optional `out` that receives the result, and creates a new `Vec3` when `out` is omitted._

```haxe
static function sZero(?out:Vec3):Vec3
static function sOne(?out:Vec3):Vec3
static function sAxisX(?out:Vec3):Vec3
static function sAxisY(?out:Vec3):Vec3
static function sAxisZ(?out:Vec3):Vec3
static function sReplicate(inValue:Float, ?out:Vec3):Vec3
function GetX():Float
function GetY():Float
function GetZ():Float
function SetX(inX:Float):Void
function SetY(inY:Float):Void
function SetZ(inZ:Float):Void
function Set(inX:Float, inY:Float, inZ:Float):Void
function Length():Float
function LengthSq():Float
function Normalized(?out:Vec3):Vec3
function Dot(inRHS:Vec3):Float
function Cross(inRHS:Vec3, ?out:Vec3):Vec3
function AddVec3(inV:Vec3, ?out:Vec3):Vec3
function SubVec3(inV:Vec3, ?out:Vec3):Vec3
function MulFloat(inV:Float, ?out:Vec3):Vec3
function IsNearZero(?inMaxDistSq:Float = 1e-12):Bool
function IsClose(inV:Vec3, ?inMaxDistSq:Float = 1e-12):Bool
```

- `sZero`: Returns (0, 0, 0).
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
- `sOne`: Returns (1, 1, 1).
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
- `sAxisX`: Returns (1, 0, 0).
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
- `sAxisY`: Returns (0, 1, 0).
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
- `sAxisZ`: Returns (0, 0, 1).
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
- `sReplicate`: Returns a vector with one value in each component.
  - `inValue`: The value.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
- `GetX`: Returns the x component.
  - returns: The component.
- `GetY`: Returns the y component.
  - returns: The component.
- `GetZ`: Returns the z component.
  - returns: The component.
- `SetX`: Sets the x component.
  - `inX`: The component.
- `SetY`: Sets the y component.
  - `inY`: The component.
- `SetZ`: Sets the z component.
  - `inZ`: The component.
- `Set`: Sets the three components.
  - `inX`: The x component.
  - `inY`: The y component.
  - `inZ`: The z component.
- `Length`: Returns the vector's length.
  - returns: The length.
- `LengthSq`: Returns the square of the vector's length.
  - returns: The length squared.
- `Normalized`: Returns the vector scaled to a length of 1.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The vector.
- `Dot`: Returns the dot product with another vector.
  - `inRHS`: The other vector.
  - returns: The dot product.
- `Cross`: Returns the cross product with another vector.
  - `inRHS`: The other vector.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be either vector.
  - returns: The cross product.
- `AddVec3`: Returns the sum with another vector.
  - `inV`: The other vector.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be either vector.
  - returns: The sum.
- `SubVec3`: Returns the difference from another vector.
  - `inV`: The vector subtracted.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be either vector.
  - returns: The difference.
- `MulFloat`: Returns the vector multiplied by a number.
  - `inV`: The number.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The product.
- `IsNearZero`: Returns whether the vector is within a distance of (0, 0, 0).
  - `inMaxDistSq`: Optional. The square of the distance; defaults to 1e-12.
  - returns: True when the vector is that close.
- `IsClose`: Returns whether the vector is within a distance of another.
  - `inV`: The other vector.
  - `inMaxDistSq`: Optional. The square of the distance; defaults to 1e-12.
  - returns: True when the vectors are that close.
