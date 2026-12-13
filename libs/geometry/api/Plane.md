# Plane

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Plane.hx`](../src/helix/geometry/Plane.hx), `import helix.geometry.Plane;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a plane: a point is on the plane when `normal` dot the point, plus `distance`, is 0, and in front of the plane when that sum is above 0.

```haxe
var floor = Plane.fromPointNormal(0, 2, 0, 0, 1, 0); // facing up, 2 above the origin
var height = floor.getDistanceTo(player.x, player.y, player.z); // below 0 under the floor
```

`set` and `copyFrom` change this plane and return it. The others write their result into an optional out, the last argument, and return it: a new value when omitted.

```haxe
function new(?normalX:Float = 0., ?normalY:Float = 1., ?normalZ:Float = 0., ?distance:Float = 0.)
static function fromPointNormal(x:Float, y:Float, z:Float, normalX:Float, normalY:Float, normalZ:Float, ?out:Plane):Plane
static function fromPoints(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:Plane):Plane
static function intersectPlanes(a:Plane, b:Plane, c:Plane, ?out:Vector3):Null<Vector3>
final normal:Vector3
var distance:Float
function set(normalX:Float, normalY:Float, normalZ:Float, distance:Float):Plane
function copyFrom(other:Plane):Plane
function getDistanceTo(x:Float, y:Float, z:Float):Float
function getClosestPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function intersectSegment(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, ?out:Vector3):Null<Vector3>
function intersectsSphere(sphere:Sphere):Bool
function intersectsBounds(bounds:Aabb3d):Bool
function transform(matrix:Matrix4, ?out:Plane):Plane
```

- `new`: Creates a plane, the ground facing up (+y) unless specified.
  - `normalX`: Optional. The x of the direction the plane faces, of length 1; defaults to 0.
  - `normalY`: Optional. The direction's y; defaults to 1.
  - `normalZ`: Optional. The direction's z; defaults to 0.
  - `distance`: Optional. How far the origin is in front of the plane; defaults to 0.
- `fromPointNormal`: Returns the plane through a point, facing a direction.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `normalX`: The x of the direction the plane faces, of any length.
  - `normalY`: The direction's y.
  - `normalZ`: The direction's z.
  - `out`: Optional. The plane to populate; a new one when omitted.
  - returns: The plane. A direction of length 0 produces a plane facing up (+y).
- `fromPoints`: Returns the plane through three points, facing the side the points proceed counterclockwise on.
  - `ax`: The first point's x.
  - `ay`: The first point's y.
  - `az`: The first point's z.
  - `bx`: The second point's x.
  - `by`: The second point's y.
  - `bz`: The second point's z.
  - `cx`: The third point's x.
  - `cy`: The third point's y.
  - `cz`: The third point's z.
  - `out`: Optional. The plane to populate; a new one when omitted.
  - returns: The plane. Three points in a line produce a plane through the first point, facing up (+y).
- `intersectPlanes`: Returns the point three planes share.
  - `a`: The first plane.
  - `b`: The second plane.
  - `c`: The third plane.
  - `out`: Optional. The vector to populate when the planes share a point; a new one when omitted.
  - returns: The point; null when the planes don't share exactly one point (two of them parallel, or all three along one line), the out unchanged.
- `normal`: Gets the direction the plane faces, of length 1.
- `distance`: Gets or sets how far the origin is in front of the plane.
- `set`: Sets the plane's normal and distance.
  - `normalX`: The x of the direction the plane faces, of length 1.
  - `normalY`: The direction's y.
  - `normalZ`: The direction's z.
  - `distance`: How far the origin is in front of the plane.
  - returns: This plane.
- `copyFrom`: Sets the plane's normal and distance to another plane's.
  - `other`: The plane to copy.
  - returns: This plane.
- `getDistanceTo`: Returns how far a point is in front of the plane.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: The distance: 0 on the plane, below 0 behind the plane.
- `getClosestPoint`: Returns the point on the plane nearest a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point.
- `intersectSegment`: Returns where the segment between two points crosses the plane.
  - `ax`: The segment's start x.
  - `ay`: The start's y.
  - `az`: The start's z.
  - `bx`: The segment's end x.
  - `by`: The end's y.
  - `bz`: The end's z.
  - `out`: Optional. The vector to populate when the segment crosses; a new one when omitted.
  - returns: The crossing, an end on the plane included; the start for a segment lying in the plane. null when both ends are on one side, the out unchanged.
- `intersectsSphere`: Returns whether a sphere touches or crosses the plane.
  - `sphere`: The sphere.
  - returns: true when part of the sphere is on the plane; false for an empty sphere.
- `intersectsBounds`: Returns whether a box touches or crosses the plane.
  - `bounds`: The box.
  - returns: true when part of the box is on the plane; false for an empty box.
- `transform`: Returns this plane moved by a matrix: the plane through the moved points of this plane, its front the moved front.
  - `matrix`: The matrix, which may scale each axis by its own amount, shear and mirror.
  - `out`: Optional. The plane to populate; a new one when omitted. It may be this plane.
  - returns: The moved plane. A matrix that flattens this plane to a line or a point retains this plane's normal.
