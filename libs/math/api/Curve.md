# Curve

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Curve.hx`](../src/helix/math/Curve.hx), `import helix.math.Curve;`

Represents a curve through or near points in 2 or 3 dimensions: a camera rail, a patrol path, a projectile's arc.

A curve is created by `through`, `bezier` or `polyline`, and its points are fixed once created. It is queried for where it is and which way it heads at a parameter t, from 0 at its start to 1 at its end, and how long it is. Equal steps of t are not equal distances along it: `getParameterAtDistance` determines the t at a distance, for moving along it at a steady speed. Points are passed flat, x, y or x, y, z each.

```haxe
var rail = Curve.through([0, 0, 100, 50, 200, 0]);
var t = rail.getParameterAtDistance(speed * time);
var x = rail.getX(t), y = rail.getY(t);
```

```haxe
static function through(points:Array<Float>, ?dimensionCount:Int = 2, ?closed:Bool = false):Curve
static function bezier(points:Array<Float>, ?dimensionCount:Int = 2):Curve
static function polyline(points:Array<Float>, ?dimensionCount:Int = 2, ?closed:Bool = false):Curve
var kind(default, null):CurveKind
var dimensionCount(default, null):Int
var closed(default, null):Bool
var pointCount(get, never):Int
function getPoint(pointIndex:Int, axis:Int):Float
function getX(t:Float):Float
function getY(t:Float):Float
function getZ(t:Float):Float
function computePosition(t:Float, ?out:Array<Float>):Array<Float>
function computeTangent(t:Float, ?out:Array<Float>):Array<Float>
var length(get, never):Float
function getParameterAtDistance(distance:Float):Float
```

- `through`: Returns a curve that passes smoothly through every point in order.
  - `points`: The points, flat: x, y or x, y, z each.
  - `dimensionCount`: Optional. 2 or 3; defaults to 2.
  - `closed`: Optional. Whether it returns to the first point; defaults to false.
  - returns: The curve.
  - throws `String`: Fewer than 2 points, or a count of numbers that dimensions doesn't divide.

  It is a centripetal Catmull-Rom spline, which doesn't produce loops or kinks between unevenly spaced points.
- `bezier`: Returns a curve of joined cubic Bézier pieces.
  - `points`: The first point, then three for each piece: two control points and the piece's end. Flat: x, y or x, y, z each.
  - `dimensionCount`: Optional. 2 or 3; defaults to 2.
  - returns: The curve.
  - throws `String`: A point count other than 4, 7, 10 and so on.
- `polyline`: Returns a curve straight from point to point.
  - `points`: The points, flat: x, y or x, y, z each.
  - `dimensionCount`: Optional. 2 or 3; defaults to 2.
  - `closed`: Optional. Whether it returns to the first point; defaults to false.
  - returns: The curve.
  - throws `String`: Fewer than 2 points, or a count of numbers that dimensions doesn't divide.
- `kind`: Gets how the curve passes its points.
- `dimensionCount`: Gets the number of dimensions: 2 or 3.
- `closed`: Gets a value indicating whether the curve returns to its start.
- `pointCount`: Gets the number of points the curve was created with.
- `getPoint`: Returns one coordinate of one of the points the curve was created with.
  - `pointIndex`: The point's index.
  - `axis`: The axis: 0 for x, 1 for y, 2 for z.
  - returns: The coordinate, or 0 for an index or axis out of range.
- `getX`: Returns the x coordinate at a parameter.
  - `t`: The parameter: 0 at the start, 1 at the end.
  - returns: The x coordinate.

  A parameter outside 0 to 1 is clamped to it, or wrapped around a closed curve.
- `getY`: Returns the y coordinate at a parameter, as `getX` does.
  - `t`: The parameter: 0 at the start, 1 at the end.
  - returns: The y coordinate.
- `getZ`: Returns the z coordinate at a parameter, as `getX` does.
  - `t`: The parameter: 0 at the start, 1 at the end.
  - returns: The z coordinate, or 0 in 2 dimensions.
- `computePosition`: Returns the position at a parameter, every coordinate at once.
  - `t`: The parameter: 0 at the start, 1 at the end.
  - `out`: Optional. The array to populate with x and y, and z in 3 dimensions; a new one when omitted.
  - returns: The position.
- `computeTangent`: Returns the direction the curve heads at a parameter.
  - `t`: The parameter: 0 at the start, 1 at the end.
  - `out`: Optional. The array to populate with the direction as a unit vector, x and y, and z in 3 dimensions; zeros where the curve doesn't move. A new one when omitted.
  - returns: The direction.
- `length`: Gets the curve's length, measured along it in 16 straight pieces between each two points.
- `getParameterAtDistance`: Returns the parameter at a distance along the curve from its start.
  - `distance`: The distance from the start.
  - returns: The parameter, from 0 to 1.

  Steps of equal distance move at a steady speed, where equal steps of t don't. A distance past the ends is clamped to them, or wrapped around a closed curve.
