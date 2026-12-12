# Vector4

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Vector4.hx`](../src/helix/math/Vector4.hx), `import helix.math.Vector4;`

Represents a vector of 4 numbers: a point before its perspective divide, a tangent with its handedness, a plane, or any four a shader reads, as its user means it.

Each operation writes its result into an optional out, the last argument, and returns it. Without one it creates a new vector, and this one remains unchanged; with this vector as the out, it works in place (`v.normalize(v)`). The out may be this vector or any other argument, as every input is read before anything is written, and calls chain through what each returns (`a.add(b, a).scale(2, a)`). `set` and `copyFrom` change this vector and return it. A number computed from vectors (`dot`, `distance`) is a method, a number of one (`length`) a property. See `Quaternion` for a rotation, which has four numbers too and its own operations.

It uses only addition, subtraction, multiplication, division and square roots, which agree on every target, so a vector is computed identically everywhere.

```haxe
var clip = new Vector4(x, y, z, 1);
var plane = new Vector4(0, 1, 0, -height).normalize();
```

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?x:Float, ?y:Float, ?z:Float, ?w:Float}
```

```haxe
static function lerp(from:Vector4, to:Vector4, amount:Float, ?out:Vector4):Vector4
static function hermite(from:Vector4, fromTangent:Vector4, to:Vector4, toTangent:Vector4, amount:Float, ?out:Vector4):Vector4
var x:Float
var y:Float
var z:Float
var w:Float
function set(x:Float, y:Float, z:Float, w:Float):Vector4
function copyFrom(other:Vector4):Vector4
function copy(?out:Vector4):Vector4
function add(other:Vector4, ?out:Vector4):Vector4
function subtract(other:Vector4, ?out:Vector4):Vector4
function scale(factor:Float, ?out:Vector4):Vector4
function addScaled(other:Vector4, factor:Float, ?out:Vector4):Vector4
function negate(?out:Vector4):Vector4
function inverse(?out:Vector4):Vector4
function normalize(?out:Vector4):Vector4
function multiply(other:Vector4, ?out:Vector4):Vector4
function divide(other:Vector4, ?out:Vector4):Vector4
function min(other:Vector4, ?out:Vector4):Vector4
function max(other:Vector4, ?out:Vector4):Vector4
function clamp(min:Vector4, max:Vector4, ?out:Vector4):Vector4
function clampLength(min:Float, max:Float, ?out:Vector4):Vector4
function moveToward(target:Vector4, step:Float, ?out:Vector4):Vector4
var length(get, never):Float
var lengthSquared(get, never):Float
function dot(other:Vector4):Float
function distance(other:Vector4):Float
function distanceSquared(other:Vector4):Float
function equals(other:Vector4, ?tolerance:Float = 0.):Bool
```

- `lerp`: Returns the vector a fraction of the way from one vector to another.
  - `from`: The vector at 0.
  - `to`: The vector at 1.
  - `amount`: The fraction.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be from or to.
  - returns: The vector.

  A fraction outside 0 to 1 extends past the ends.
- `hermite`: Returns the point on a curve from one point to another, the curve departing and arriving along two tangents (a cubic Hermite curve).
  - `from`: The point at 0.
  - `fromTangent`: The curve's direction and speed departing `from`.
  - `to`: The point at 1.
  - `toTangent`: The curve's direction and speed arriving at `to`.
  - `amount`: How far along, 0 to 1.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be any of the four.
  - returns: The point.
- `x`: Gets or sets the x coordinate.
- `y`: Gets or sets the y coordinate.
- `z`: Gets or sets the z coordinate.
- `w`: Gets or sets the w coordinate.
- `set`: Sets the coordinates.
  - `x`: The x coordinate.
  - `y`: The y coordinate.
  - `z`: The z coordinate.
  - `w`: The w coordinate.
  - returns: This vector.
- `copyFrom`: Sets the coordinates to another vector's.
  - `other`: The vector to copy.
  - returns: This vector.
- `copy`: Returns a separate vector with this one's coordinates.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The copy.
- `add`: Returns this vector plus another.
  - `other`: The vector to add.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The sum.
- `subtract`: Returns this vector minus another.
  - `other`: The vector to subtract.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The difference.
- `scale`: Returns this vector with every coordinate multiplied by a number.
  - `factor`: The number.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The scaled vector.
- `addScaled`: Returns this vector plus another times a number.
  - `other`: The vector to add.
  - `factor`: The number it is multiplied by first.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The sum.
- `negate`: Returns this vector with every coordinate negated.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The negated vector.
- `inverse`: Returns 1 divided by each of this vector's coordinates.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The inverted vector. A coordinate of 0 becomes an infinite one.
- `normalize`: Returns this vector scaled to length 1, the proportions of its coordinates preserved.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The vector of length 1, or of length 0.

  A vector of length 0 stays 0.
- `multiply`: Returns this vector times another, coordinate by coordinate.
  - `other`: The vector to multiply by.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The product.
- `divide`: Returns this vector divided by another, coordinate by coordinate.
  - `other`: The vector to divide by.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The quotient.
- `min`: Returns the lesser of this vector's and another's coordinates, each coordinate on its own.
  - `other`: The other vector.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The least coordinates.
- `max`: Returns the greater of this vector's and another's coordinates, each coordinate on its own.
  - `other`: The other vector.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The greatest coordinates.
- `clamp`: Returns this vector with each coordinate clamped between two other vectors' coordinates.
  - `min`: The least coordinates.
  - `max`: The greatest coordinates.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or either bound.
  - returns: The clamped vector.

  A coordinate's two bounds in the wrong order are swapped.
- `clampLength`: Returns this vector with its length clamped between two lengths, its direction unchanged.
  - `min`: The least length.
  - `max`: The greatest length.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The clamped vector.

  A vector of length 0 stays 0. Bounds in the wrong order are swapped.
- `moveToward`: Returns this point moved toward a target by at most a step.
  - `target`: The point to move toward.
  - `step`: The most distance to move.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the target.
  - returns: The moved point.

  The point reaches the target exactly. With a step of 0 or less, the point remains where it is.
- `length`: Gets the length.
- `lengthSquared`: Gets the length squared, which is quicker to compute than the length and orders vectors alike.
- `dot`: Returns the dot product with another vector: each coordinate times the other's, summed.
  - `other`: The other vector.
  - returns: The dot product.
- `distance`: Returns the distance to another vector.
  - `other`: The other vector.
  - returns: The distance.
- `distanceSquared`: Returns the distance to another vector squared, which is quicker to compute than the distance and orders distances alike.
  - `other`: The other vector.
  - returns: The distance squared.
- `equals`: Returns whether another vector is the same, within a tolerance on each coordinate.
  - `other`: The other vector.
  - `tolerance`: Optional. The most each coordinate may differ by, multiplied by the larger coordinate's size when that size is over 1; defaults to 0, exactly equal.
  - returns: True when every coordinate is within the tolerance.
