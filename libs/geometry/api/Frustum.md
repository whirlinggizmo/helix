# Frustum

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Frustum.hx`](../src/helix/geometry/Frustum.hx), `import helix.geometry.Frustum;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Represents the volume in a view: six planes bounding a volume, from any view-projection matrix.

It reports whether something is in view, so what isn't can be skipped before it is drawn: a camera's (`Camera3d.computeFrustum`), a light's that casts shadows, or a box dragged out to select with. Each test errs toward "in view": something near a corner outside it may be counted in, but a thing in it is never counted out.

```haxe
camera.computeFrustum(aspect, frustum);
for (thing in things)
	if (frustum.intersectsBounds(thing.bounds))
		draw(thing);
```

```haxe
function new()
static function fromMatrix(viewProjection:Matrix4, ?out:Frustum):Frustum
final planes:Array<Float>
function copyFrom(other:Frustum):Frustum
function contains(x:Float, y:Float, z:Float):Bool
function intersectsSphere(sphere:Sphere):Bool
function intersectsBounds(bounds:Aabb3d):Bool
function getPlane(index:Int, ?out:Plane):Plane
```

- `new`: Creates a frustum that contains everything until it is set from a matrix (`fromMatrix`).
- `fromMatrix`: Returns the volume a view-projection matrix displays: what lands inside GL's clip space, -1 to 1 on each axis.
  - `viewProjection`: The view matrix composed with the projection (`Matrix4.compose(view, projection)`).
  - `out`: Optional. The frustum to populate; a new one when omitted.
  - returns: The frustum.
- `planes`: Gets the planes' 24 numbers: left, right, bottom, top, near and far, each a, b, c and d, where a point (x, y, z) is on the inside when a x + b y + c z + d is 0 or more. Each plane's (a, b, c) is of length 1, so that sum is the distance from it.
- `copyFrom`: Sets this frustum to another's planes.
  - `other`: The frustum to copy.
  - returns: This frustum.
- `contains`: Returns whether a point is inside.
  - `x`: The point's x, in the matrix's world units.
  - `y`: The point's y.
  - `z`: The point's z.
  - returns: True when it is inside or on a plane.
- `intersectsSphere`: Returns whether a sphere is at least partly inside.
  - `sphere`: The sphere, in the matrix's world units.
  - returns: True when some of it may be inside.

  An empty sphere is never inside.
- `intersectsBounds`: Returns whether a box is at least partly inside.
  - `bounds`: The box, in the matrix's world units.
  - returns: True when some of it may be inside.

  An empty box is never inside.
- `getPlane`: Returns one of the six planes, facing into the frustum.
  - `index`: Which plane: 0 the left, 1 the right, 2 the bottom, 3 the top, 4 the near and 5 the far.
  - `out`: Optional. The plane to populate; a new one when omitted.
  - returns: The plane, a point inside the frustum in front of it.
