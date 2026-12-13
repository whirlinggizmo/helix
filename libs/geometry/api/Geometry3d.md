# Geometry3d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Geometry3d.hx`](../src/helix/geometry/Geometry3d.hx), `import helix.geometry.Geometry3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Provides tests on points, segments and triangles in space, their points passed as plain numbers, as `Geometry2d` does in a plane.

```haxe
// How far a ball is from a rail, and the point of the rail the ball is nearest.
var nearest = Geometry3d.getClosestPointOnSegment(ball.x, ball.y, ball.z, 0, 1, 0, 10, 1, 0);
```

Each test that returns a point writes it into an optional out, the last argument, and returns it: a new vector when omitted.

```haxe
static function getClosestPointOnSegment(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, ?out:Vector3):Vector3
static function getDistanceToSegment(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float):Float
static function getClosestPointOnTriangle(x:Float, y:Float, z:Float, ax:Float, ay:Float, az:Float, bx:Float, by:Float, bz:Float, cx:Float, cy:Float, cz:Float, ?out:Vector3):Vector3
static function getClosestPointsBetweenSegments(a1x:Float, a1y:Float, a1z:Float, a2x:Float, a2y:Float, a2z:Float, b1x:Float, b1y:Float, b1z:Float, b2x:Float, b2y:Float, b2z:Float, ?outA:Vector3, ?outB:Vector3):Float
```

- `getClosestPointOnSegment`: Returns the point on a segment nearest a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `ax`: The segment's start x.
  - `ay`: The start's y.
  - `az`: The start's z.
  - `bx`: The segment's end x.
  - `by`: The end's y.
  - `bz`: The end's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point; the start for a segment of length 0.
- `getDistanceToSegment`: Returns how far a point is from a segment.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `ax`: The segment's start x.
  - `ay`: The start's y.
  - `az`: The start's z.
  - `bx`: The segment's end x.
  - `by`: The end's y.
  - `bz`: The end's z.
  - returns: The distance.
- `getClosestPointOnTriangle`: Returns the point on a triangle nearest a point: inside the triangle, on an edge or at a corner.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: The point's z.
  - `ax`: The first corner's x.
  - `ay`: The first corner's y.
  - `az`: The first corner's z.
  - `bx`: The second corner's x.
  - `by`: The second corner's y.
  - `bz`: The second corner's z.
  - `cx`: The third corner's x.
  - `cy`: The third corner's y.
  - `cz`: The third corner's z.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The nearest point. A triangle without area is treated as the segment or the point its corners form.
- `getClosestPointsBetweenSegments`: Determines where two segments are nearest each other.
  - `a1x`: The first segment's start x.
  - `a1y`: The first segment's start y.
  - `a1z`: The first segment's start z.
  - `a2x`: The first segment's end x.
  - `a2y`: The first segment's end y.
  - `a2z`: The first segment's end z.
  - `b1x`: The second segment's start x.
  - `b1y`: The second segment's start y.
  - `b1z`: The second segment's start z.
  - `b2x`: The second segment's end x.
  - `b2y`: The second segment's end y.
  - `b2z`: The second segment's end z.
  - `outA`: Optional. Set to the point on the first segment.
  - `outB`: Optional. Set to the point on the second segment.
  - returns: How far apart the two points are: 0 when the segments cross. Parallel segments produce the first segment's start and the point of the second nearest that start, or the nearest pair of ends when that start is past the second segment.
