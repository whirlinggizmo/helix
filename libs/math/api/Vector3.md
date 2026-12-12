# Vector3

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Vector3.hx`](../src/helix/math/Vector3.hx), `import helix.math.Vector3;`

Represents a vector in 3 dimensions: a position or a direction, as its user means it.

Each operation writes its result into an optional out, the last argument, and returns it. Without one it creates a new vector, and this one remains unchanged; with this vector as the out, it works in place (`v.normalize(v)`). The out may be this vector or any other argument, as every input is read before anything is written, and calls chain through what each returns (`a.add(b, a).scale(2, a)`). `set` and `copyFrom` change this vector and return it. A number computed from vectors (`dot`, `distance`) is a method, a number of one (`length`) a property. `Matrix4` distinguishes positions and directions by its methods: `transformPoint` moves a position, `transformDirection` only turns and scales a direction.

It uses only addition, subtraction, multiplication, division and square roots, which agree on every target, so a vector is computed identically everywhere. Space is right-handed with +y up, as every 3D type here.

```haxe
position.addScaled(velocity, dt, position);
var toward = target.subtract(position).normalize();
var right = forward.cross(up);
```

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?x:Float, ?y:Float, ?z:Float}
```

```haxe
static function lerp(from:Vector3, to:Vector3, amount:Float, ?out:Vector3):Vector3
static function hermite(from:Vector3, fromTangent:Vector3, to:Vector3, toTangent:Vector3, amount:Float, ?out:Vector3):Vector3
static function orthoNormalize(first:Vector3, second:Vector3):Void
static function barycentric(point:Vector3, a:Vector3, b:Vector3, c:Vector3, ?out:Vector3):Vector3
var x:Float
var y:Float
var z:Float
function set(x:Float, y:Float, z:Float):Vector3
function copyFrom(other:Vector3):Vector3
function copy(?out:Vector3):Vector3
function add(other:Vector3, ?out:Vector3):Vector3
function subtract(other:Vector3, ?out:Vector3):Vector3
function scale(factor:Float, ?out:Vector3):Vector3
function addScaled(other:Vector3, factor:Float, ?out:Vector3):Vector3
function negate(?out:Vector3):Vector3
function inverse(?out:Vector3):Vector3
function normalize(?out:Vector3):Vector3
function cross(other:Vector3, ?out:Vector3):Vector3
function multiply(other:Vector3, ?out:Vector3):Vector3
function divide(other:Vector3, ?out:Vector3):Vector3
function min(other:Vector3, ?out:Vector3):Vector3
function max(other:Vector3, ?out:Vector3):Vector3
function clamp(min:Vector3, max:Vector3, ?out:Vector3):Vector3
function clampLength(min:Float, max:Float, ?out:Vector3):Vector3
function moveToward(target:Vector3, step:Float, ?out:Vector3):Vector3
function reflect(normal:Vector3, ?out:Vector3):Vector3
function refract(normal:Vector3, ratio:Float, ?out:Vector3):Vector3
function angleTo(other:Vector3):Float
function project(onto:Vector3, ?out:Vector3):Vector3
function reject(from:Vector3, ?out:Vector3):Vector3
function perpendicular(?out:Vector3):Vector3
function rotate(axis:Vector3, radians:Float, ?out:Vector3):Vector3
var length(get, never):Float
var lengthSquared(get, never):Float
function dot(other:Vector3):Float
function distance(other:Vector3):Float
function distanceSquared(other:Vector3):Float
function equals(other:Vector3, ?tolerance:Float = 0.):Bool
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
- `orthoNormalize`: Orthonormalizes two vectors, in place.
  - `first`: The vector whose direction is preserved.
  - `second`: The vector turned to be square to `first`, in the plane the two vectors span.
- `barycentric`: Returns a point's weights among a triangle's three corners (barycentric coordinates).
  - `point`: The point, in the triangle's plane.
  - `a`: The first corner.
  - `b`: The second corner.
  - `c`: The third corner.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be any of the four.
  - returns: The weights of `a`, `b` and `c`, which add to 1.
- `x`: Gets or sets the x coordinate.
- `y`: Gets or sets the y coordinate.
- `z`: Gets or sets the z coordinate.
- `set`: Sets the coordinates.
  - `x`: The x coordinate.
  - `y`: The y coordinate.
  - `z`: The z coordinate.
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
- `addScaled`: Returns this vector plus another times a number, as a position moves by a velocity over a time step.
  - `other`: The vector to add.
  - `factor`: The number it is multiplied by first.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The sum.
- `negate`: Returns this vector turned the other way: every coordinate negated.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The negated vector.
- `inverse`: Returns 1 divided by each of this vector's coordinates.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The inverted vector. A coordinate of 0 becomes an infinite one.
- `normalize`: Returns this vector scaled to length 1, its direction preserved.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The vector of length 1, or of length 0.

  A vector of length 0 stays 0.
- `cross`: Returns the cross product with another vector: at right angles to both, as long as the area they span, by the right-hand rule (x cross y is z).
  - `other`: The other vector.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The cross product; of length 0 when they are parallel.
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
- `angleTo`: Returns the angle between this vector and another, in radians.
  - `other`: The other vector.
  - returns: The angle, 0 to pi.
- `project`: Returns the part of this vector that lies along another.
  - `onto`: The vector to project onto, of any length but 0.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The projection.
- `reject`: Returns the part of this vector that is square to another: this vector less its projection.
  - `from`: The vector to be square to, of any length but 0.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the other.
  - returns: The rejection.
- `perpendicular`: Returns a vector square to this one: this vector crossed with the axis this vector lies least along.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector.
  - returns: The perpendicular vector, of length 0 when this vector is.
- `rotate`: Returns this point turned around an axis through the origin.
  - `axis`: The axis, of any length. With an axis of length 0, the point remains where it is.
  - `radians`: The angle, by the right-hand rule around the axis.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be this vector or the axis.
  - returns: The turned point.
- `length`: Gets the length.
- `lengthSquared`: Gets the length squared, which is quicker to compute than the length and orders vectors alike.
- `dot`: Returns the dot product with another vector: the product of their lengths and the cosine of the angle between them.
  - `other`: The other vector.
  - returns: The dot product; 0 when they are at right angles.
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
