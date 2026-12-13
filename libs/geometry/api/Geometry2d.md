# Geometry2d

[Back to the library](README.md)

*class* in [`libs/geometry/src/helix/geometry/Geometry2d.hx`](../src/helix/geometry/Geometry2d.hx), `import helix.geometry.Geometry2d;`
Types of other libraries it names: [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Provides tests on points, segments, triangles, polygons and circles in a plane, their points passed as plain numbers.

Lines that are parallel within a ten-millionth (by the cross product of their directions) don't cross.

```haxe
static function intersectSegments(ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float, dy:Float, ?out:Vector2):Bool
static function isPointInTriangle(x:Float, y:Float, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float):Bool
static function isPointInPolygon(x:Float, y:Float, points:Array<Float>):Bool
static function getDistanceToSegment(x:Float, y:Float, ax:Float, ay:Float, bx:Float, by:Float):Float
static function intersectsCircleSegment(cx:Float, cy:Float, radius:Float, ax:Float, ay:Float, bx:Float, by:Float):Bool
```

- `intersectSegments`: Returns whether two segments cross, and where. Parallel segments, overlapping ones too, don't.
  - `ax`: The first segment's start x.
  - `ay`: Its start y.
  - `bx`: Its end x.
  - `by`: Its end y.
  - `cx`: The second segment's start x.
  - `cy`: Its start y.
  - `dx`: Its end x.
  - `dy`: Its end y.
  - `out`: Optional. Set to where they cross, when they do: on the first segment, at its fraction.
  - returns: True when they cross, their ends included.

  Each segment is a start plus a fraction of its direction, and they cross when both fractions are from 0 to 1, so a nearly vertical or nearly horizontal segment is tested as any other.
- `isPointInTriangle`: Returns whether a point is inside a triangle, its edges not included.
  - `x`: The point's x.
  - `y`: Its y.
  - `ax`: The triangle's first corner's x.
  - `ay`: Its y.
  - `bx`: The second corner's x.
  - `by`: Its y.
  - `cx`: The third corner's x.
  - `cy`: Its y.
  - returns: True when it is inside; false for a triangle without area.
- `isPointInPolygon`: Returns whether a point is inside a polygon, by how many of its edges a ray from the point crosses. A point on an edge may count either way.
  - `x`: The point's x.
  - `y`: Its y.
  - `points`: The polygon's corners in order, flat: x, y, x, y.
  - returns: True when it is inside; false for fewer than 3 corners.
- `getDistanceToSegment`: Returns how far a point is from the nearest point of a segment.
  - `x`: The point's x.
  - `y`: Its y.
  - `ax`: The segment's start x.
  - `ay`: Its start y.
  - `bx`: Its end x.
  - `by`: Its end y.
  - returns: The distance.
- `intersectsCircleSegment`: Returns whether a circle and a segment touch.
  - `cx`: The circle's center x.
  - `cy`: Its center y.
  - `radius`: Its radius.
  - `ax`: The segment's start x.
  - `ay`: Its start y.
  - `bx`: Its end x.
  - `by`: Its end y.
  - returns: True when they touch, the circle's edge included.
