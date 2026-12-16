# Ray3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Ray3d.hx`](../src/helix/geometry/Ray3d.hx), `import helix.geometry.Ray3d;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a ray: a point it starts from and a direction it extends in, for picking and line of sight.

A ray meets a plane, a sphere, bounds, a triangle or a mesh at most once: the first point at or after its origin. Starting inside a sphere, bounds or a closed mesh, that is where it exits. Each test returns where, as a `RayHit3d`, or null when the ray misses, its out unchanged. A hit's distance is how far along the direction it is, in the direction's lengths: with a direction of length 1, in world units. With an out, the tests don't allocate.

Natively the generated C++ is compiled with `-ffp-contract=off` on GCC and clang, so that fused multiply-adds don't change the rounding.

```haxe
function new()
final origin:Vector3
final direction:Vector3
function set(x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Ray3d
function copyFrom(other:Ray3d):Ray3d
function computePoint(distance:Float, ?out:Vector3):Vector3
function transform(matrix:Matrix4, ?out:Ray3d):Ray3d
function intersectPlane(plane:Plane, ?out:RayHit3d):Null<RayHit3d>
function intersectSphere(sphere:Sphere, ?out:RayHit3d):Null<RayHit3d>
function intersectBounds(bounds:Aabb3d, ?out:RayHit3d):Null<RayHit3d>
function intersectTriangle(ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:RayHit3d):Null<RayHit3d>
function intersectMesh(mesh:MeshData, ?transform:Matrix4, ?out:RayHit3d):Null<RayHit3d>
```

- `new`: Creates a ray from the origin along -z.
- `origin`: Gets the point it starts from.
- `direction`: Gets the direction it extends in; any length but 0.
- `set`: Sets the origin and the direction.
  - `x`: The origin's x.
  - `y`: Its y.
  - `z`: Its z.
  - `dx`: The direction's x.
  - `dy`: Its y.
  - `dz`: Its z.
  - returns: This ray.
- `copyFrom`: Copies another ray into this one.
  - `other`: The ray.
  - returns: This ray.
- `computePoint`: Returns the point a distance along the ray.
  - `distance`: How far, in the direction's lengths.
  - `out`: Optional. Set to the point.
  - returns: The point.
- `transform`: Returns the ray moved by a transform: its origin as a point, its direction as a direction. A ray converted to a mesh's own space with its transform's inverse meets the mesh where the world's ray meets the mesh drawn with the transform.
  - `matrix`: The transform.
  - `out`: Optional. Set to the moved ray; may be this one.
  - returns: The moved ray.
- `intersectPlane`: Returns where the ray meets a plane, from either side. The hit's normal is the plane's.
  - `plane`: The plane.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when the ray extends along the plane or away from it.
- `intersectSphere`: Returns where the ray meets a sphere: where it enters, or from inside, where it exits. The hit's normal points out of the sphere.
  - `sphere`: The sphere; an empty one is never met.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when it misses or the sphere is behind it.
- `intersectBounds`: Returns where the ray meets bounds: where it enters, or from inside, where it exits. The hit's normal points out of the face it is on.
  - `bounds`: The bounds; empty ones are never met.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when it misses or the bounds are behind it.
- `intersectTriangle`: Returns where the ray meets a triangle, from either side. The hit's normal is the triangle's front's: the side its corners are counterclockwise from.
  - `ax`: The first corner's x.
  - `ay`: Its y.
  - `az`: Its z.
  - `bx`: The second corner's x.
  - `by`: Its y.
  - `bz`: Its z.
  - `cx`: The third corner's x.
  - `cy`: Its y.
  - `cz`: Its z.
  - `out`: Optional. Set to the hit.
  - returns: The hit; null when it misses, extends along it, or the triangle doesn't have an area.
- `intersectMesh`: Returns where the ray first meets a mesh's triangles, from either side, as `intersectTriangle` meets each. With a transform, the hit's point, normal and distance are in the ray's space, the world's, as the other tests' are.
  - `mesh`: The mesh.
  - `transform`: Optional. Where the mesh is: its positions are moved by it. Omitted, they are as they are.
  - `out`: Optional. Set to the hit; its `triangleIndex` indicates which, counted in the order the indices (or the vertices) list them.
  - returns: The nearest hit; null when it doesn't meet any.

  A ray at an edge or a corner that triangles share meets one of them, so it doesn't pass through a closed mesh.
