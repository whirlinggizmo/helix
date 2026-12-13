# RayHit3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/RayHit3d.hx`](../src/helix/geometry/RayHit3d.hx), `import helix.geometry.RayHit3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents where a ray meets something (`Ray3d`'s tests): how far along it, the point, and the surface's normal there.

```haxe
function new()
var distance:Float
final point:Vector3
final normal:Vector3
var triangleIndex:Int
function copyFrom(other:RayHit3d):RayHit3d
```

- `new`: Creates a hit at the origin, distance 0.
- `distance`: Gets or sets how far along the ray, in its direction's lengths.
- `point`: Gets the point.
- `normal`: Gets the surface's normal at the point, of length 1.
- `triangleIndex`: Gets or sets the index of the mesh's triangle that was met (`Ray3d.intersectMesh`), counted from 0; -1 for any other test.
- `copyFrom`: Copies another hit into this one.
  - `other`: The hit.
  - returns: This hit.
