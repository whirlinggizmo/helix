# ColliderHit3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/ColliderHit3d.hx`](../src/helix/gyre/ColliderHit3d.hx), `import helix.gyre.ColliderHit3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md).


Represents where a ray meets a solid collider (`SceneLayer3d.castRay`): the collider, the place, the surface's normal there and how far along the ray.

```haxe
function new()
var collider:Null<Collider3d>
final point:Vector3
final normal:Vector3
var distance:Float
```

- `new`: Creates a hit at the origin.
- `collider`: Gets or sets the collider met.
- `point`: Gets the place, in world units, set in place.
- `normal`: Gets the surface's normal at the place, which points out of the surface and has a length of 1, set in place. A floor's is 0, 1, 0.
- `distance`: Gets or sets the distance from the ray's origin, in world units.
