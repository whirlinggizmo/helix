# Vector2

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Vector2.hx`](../src/helix/math/Vector2.hx), `import helix.math.Vector2;`

Represents a vector in 2 dimensions: a position or a direction, as its user means it.

Each operation writes its result into an optional out, the last argument, and returns it. Without one it creates a new vector, and this one remains unchanged; with this vector as the out, it works in place (`v.normalize(v)`). The out may be this vector or any other argument, as every input is read before anything is written, and calls chain through what each returns (`a.add(b, a).scale(2, a)`). `set` and `copyFrom` change this vector and return it. A number computed from vectors (`dot`, `cross`, `distance`) is a method, a number of one (`length`, `angle`) a property.

It uses only addition, subtraction, multiplication, division and square roots, which agree on every target, and `Trig` for angles, so a vector is computed identically everywhere. Angles are radians, turning from +x toward +y. Its space is its user's.

```haxe
var velocity = Vector2.fromAngle(heading, speed);
position.addScaled(velocity, dt, position);
var toward = target.subtract(position).normalize();
```

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?x:Float, ?y:Float}
```

```haxe
static function fromAngle(radians:Float, ?length:Float = 1., ?out:Vector2):Vector2
static function lerp(from:Vector2, to:Vector2, amount:Float, ?out:Vector2):Vector2
static function hermite(from:Vector2, fromTangent:Vector2, to:Vector2, toTangent:Vector2, amount:Float, ?out:Vector2):Vector2
var x:Float
var y:Float
function set(x:Float, y:Float):Vector2
function copyFrom(other:Vector2):Vector2
function copy(?out:Vector2):Vector2
function add(other:Vector2, ?out:Vector2):Vector2
function subtract(other:Vector2, ?out:Vector2):Vector2
function scale(factor:Float, ?out:Vector2):Vector2
function addScaled(other:Vector2, factor:Float, ?out:Vector2):Vector2
function negate(?out:Vector2):Vector2
function inverse(?out:Vector2):Vector2
function normalize(?out:Vector2):Vector2
function rotate(radians:Float, ?out:Vector2):Vector2
function multiply(other:Vector2, ?out:Vector2):Vector2
function divide(other:Vector2, ?out:Vector2):Vector2
function min(other:Vector2, ?out:Vector2):Vector2
function max(other:Vector2, ?out:Vector2):Vector2
function clamp(min:Vector2, max:Vector2, ?out:Vector2):Vector2
function clampLength(min:Float, max:Float, ?out:Vector2):Vector2
function moveToward(target:Vector2, step:Float, ?out:Vector2):Vector2
function reflect(normal:Vector2, ?out:Vector2):Vector2
function refract(normal:Vector2, ratio:Float, ?out:Vector2):Vector2
function angleTo(other:Vector2):Float
var length(get, never):Float
var lengthSquared(get, never):Float
var angle(get, never):Float
function dot(other:Vector2):Float
function cross(other:Vector2):Float
function distance(other:Vector2):Float
function distanceSquared(other:Vector2):Float
function equals(other:Vector2, ?tolerance:Float = 0.):Bool
```

- `fromAngle`: Returns the vector of an angle and a length.
  - `radians`: The angle from +x toward +y.
  - `length`: Optional. The length; defaults to 1.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The vector.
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
- `set`: Sets the coordinates.
  - `x`: The x coordinate.
  - `y`: The y coordinate.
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
- `scale`: Returns this vector with both coordinates multiplied by a number.
  - `factor`: The number.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The scaled vector.
- `addScaled`: Returns this vector plus another times a number, as a position moves by a velocity over a time step.
  - `other`: The vector to add.
  - `factor`: The number it is multiplied by first.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The sum.
- `negate`: Returns this vector turned the other way: both coordinates negated.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The negated vector.
- `inverse`: Returns 1 divided by each of this vector's coordinates.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The inverted vector. A coordinate of 0 becomes an infinite one.
- `normalize`: Returns this vector scaled to length 1, its direction preserved.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The vector of length 1, or of length 0.

  A vector of length 0 stays 0.
- `rotate`: Returns this vector turned around the origin.
  - `radians`: The angle; more than 0 turns from +x toward +y.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The turned vector.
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
- `reflect`: Returns this direction bounced off a surface.
  - `normal`: The surface's normal, of length 1.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the normal.
  - returns: The reflected direction.
- `refract`: Returns this direction bent as light bends entering a surface.
  - `normal`: The surface's normal, of length 1.
  - `ratio`: The refractive index of what the direction exits, over the index of what the direction enters.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the normal.
  - returns: The bent direction, or all 0 when the surface reflects the direction wholly.
- `angleTo`: Returns the angle from this vector to another, in radians.
  - `other`: The other vector.
  - returns: The angle, -pi to pi: more than 0 when the other is turned from this one toward +y.
- `length`: Gets the length.
- `lengthSquared`: Gets the length squared, which is quicker to compute than the length and orders vectors alike.
- `angle`: Gets the angle from +x toward +y, in radians, -pi to pi; 0 for a vector of length 0.
- `dot`: Returns the dot product with another vector: the product of their lengths and the cosine of the angle between them.
  - `other`: The other vector.
  - returns: The dot product; 0 when they are at right angles.
- `cross`: Returns the cross product with another vector, as a number: the product of their lengths and the sine of the angle from this one to the other.
  - `other`: The other vector.
  - returns: The cross product: more than 0 when the other is turned from this one toward +y, 0 when they are parallel.
- `distance`: Returns the distance to another vector, each treated as a position.
  - `other`: The other vector.
  - returns: The distance.
- `distanceSquared`: Returns the distance to another vector squared, which is quicker to compute than the distance and orders distances alike.
  - `other`: The other vector.
  - returns: The distance squared.
- `equals`: Returns whether another vector is the same, within a tolerance on each coordinate.
  - `other`: The other vector.
  - `tolerance`: Optional. The most each coordinate may differ by, multiplied by the larger coordinate's size when that size is over 1; defaults to 0, exactly equal.
  - returns: True when every coordinate is within the tolerance.
