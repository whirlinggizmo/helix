# Sphere

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Sphere.hx`](../src/helix/geometry/Sphere.hx), `import helix.geometry.Sphere;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a sphere: a center and a radius.

```haxe
var reach = new Sphere(tower.x, tower.y, tower.z, 12);
if (reach.contains(enemy.x, enemy.y, enemy.z))
	fire();
```

A sphere with a radius below 0 is empty: the sphere doesn't contain any point or touch any shape. `set`, `copyFrom`, `makeEmpty` and `expand` change this sphere and return it. The others write their result into an optional out, the last argument, and return it: a new value when omitted.

```haxe
function new(?x:Float = 0., ?y:Float = 0., ?z:Float = 0., ?radius:Float = 1.)
static function fromBounds(bounds:Aabb3d, ?out:Sphere):Sphere
static function fromPoints(points:Array<Float>, pointCount:Int, ?offset:Int = 0, ?stride:Int = 3, ?out:Sphere):Sphere
final center:Vector3
var radius:Float
function set(x:Float, y:Float, z:Float, radius:Float):Sphere
function copyFrom(other:Sphere):Sphere
function makeEmpty():Sphere
var isEmpty(get, never):Bool
function contains(x:Float, y:Float, z:Float):Bool
function intersects(other:Sphere):Bool
function intersectsBounds(bounds:Aabb3d):Bool
function getClosestPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
function expand(x:Float, y:Float, z:Float):Sphere
function union(other:Sphere, ?out:Sphere):Sphere
function transform(matrix:Matrix4, ?out:Sphere):Sphere
function getBounds(?out:Aabb3d):Aabb3d
```

- `new`: Creates a sphere, of radius 1 at the origin unless specified.
  - `x`: Optional. The center's x; defaults to 0.
  - `y`: Optional. The center's y; defaults to 0.
  - `z`: Optional. The center's z; defaults to 0.
  - `radius`: Optional. The radius; defaults to 1.
- `fromBounds`: Returns the smallest sphere around a box.
  - `bounds`: The box.
  - `out`: Optional. The sphere to populate; a new one when omitted.
  - returns: The sphere; an empty sphere for an empty box.
- `fromPoints`: Returns a sphere around points: its center the middle of the points' bounds, its radius the distance to the farthest point.
  - `points`: The points' numbers.
  - `pointCount`: How many points.
  - `offset`: Optional. Where the first point's x is in `points`; defaults to 0.
  - `stride`: Optional. How many numbers from one point's x to the next point's; defaults to 3.
  - `out`: Optional. The sphere to populate; a new one when omitted.
  - returns: The sphere; an empty sphere when there aren't any points.
- `center`: Gets the center.
- `radius`: Gets or sets the radius; below 0 while empty.
- `set`: Sets the sphere's center and radius.
  - `x`: The center's x.
  - `y`: The center's y.
  - `z`: The center's z.
  - `radius`: The radius.
  - returns: This sphere.
- `copyFrom`: Sets the sphere's center and radius to another sphere's.
  - `other`: The sphere to copy.
  - returns: This sphere.
- `makeEmpty`: Sets the sphere to empty: at the origin, with a radius of -1.
  - returns: This sphere.
- `isEmpty`: Gets a value indicating whether the sphere is empty: its radius is below 0.
- `contains`: Returns whether a point is inside the sphere or on its surface.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: true when the point is in the sphere; false for an empty sphere.
- `intersects`: Returns whether this sphere and another overlap, touching included.
  - `other`: The other sphere.
  - returns: true when the spheres overlap; false when either is empty.
- `intersectsBounds`: Returns whether this sphere and a box overlap, touching included.
  - `bounds`: The box.
  - returns: true when the sphere and the box overlap; false when either is empty.
- `getClosestPoint`: Returns the point in the sphere nearest a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point: the point itself when inside the sphere, and the center for an empty sphere.
- `expand`: Grows this sphere to contain a point: the smallest sphere containing the sphere as it was and the point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: This sphere. An empty sphere becomes the point, with a radius of 0.
- `union`: Returns the smallest sphere containing this sphere and another.
  - `other`: The other sphere.
  - `out`: Optional. The sphere to populate; a new one when omitted. It may be this sphere or the other.
  - returns: The union.

  An empty sphere doesn't add anything: the union with one is the other sphere.
- `transform`: Returns this sphere moved by a matrix: its center moved, its radius scaled by the largest scale the matrix applies to an axis.
  - `matrix`: The matrix.
  - `out`: Optional. The sphere to populate; a new one when omitted. It may be this sphere.
  - returns: The moved sphere, which contains every moved point of this sphere unless the matrix shears. An empty sphere stays empty.
- `getBounds`: Returns the box around this sphere.
  - `out`: Optional. The box to populate; a new one when omitted.
  - returns: The box; an empty box for an empty sphere.
