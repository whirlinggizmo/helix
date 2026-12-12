# MathTools

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/MathTools.hx`](../src/helix/math/MathTools.hx), `import helix.math.MathTools;`

Provides what Haxe's `Math` lacks for a number: clamping, wrapping, snapping, comparing, the least, greatest and size of whole numbers, powers of two, and degrees and radians.

Each function accepts the number first, so a file with `using helix.math.MathTools;` calls each on the number. `clamp`, `wrap` and `snap` return an `Int` for `Int`s and a `Float` for any other numbers.

```haxe
using helix.math.MathTools;

var volume = level.clamp(0, 1);
var column = index.clamp(0, 7); // an Int, as index is
var facing = velocity.x.sign(); // -1, 0 or 1
var radians = degrees.toRadians();
```

```haxe
static function clamp(value:Int, min:Int, max:Int):Int
static function clamp(value:Float, min:Float, max:Float):Float
static function clamp01(value:Float):Float
static function wrap(value:Int, min:Int, max:Int):Int
static function wrap(value:Float, min:Float, max:Float):Float
static function wrapAngle(angle:Float):Float
static function snap(value:Int, step:Int):Int
static function snap(value:Float, step:Float):Float
static function pingPong(value:Float, length:Float):Float
static function sign(value:Float):Int
static function equals(a:Float, b:Float, tolerance:Float):Bool
static function min(a:Int, b:Int):Int
static function max(a:Int, b:Int):Int
static function abs(value:Int):Int
static function isPowerOfTwo(value:Int):Bool
static function nextPowerOfTwo(value:Int):Int
static function toRadians(degrees:Float):Float
static function toDegrees(radians:Float):Float
```

- `clamp`: Returns a whole number clamped to a range.
  - `value`: The number.
  - `min`: The lower bound.
  - `max`: The upper bound.
  - returns: The number, or the bound the number is past.

  Bounds provided in the wrong order are swapped.
- `clamp`: Returns a value clamped to a range.
  - `value`: The value.
  - `min`: The lower bound.
  - `max`: The upper bound.
  - returns: The value, or the bound the value is past.

  Bounds provided in the wrong order are swapped.
- `clamp01`: Returns a value clamped to 0 to 1.
  - `value`: The value.
  - returns: The value, 0 below 0, or 1 above 1.
- `wrap`: Returns a whole number wrapped around into a range, as a column wraps around a row.
  - `value`: The number.
  - `min`: The range's start.
  - `max`: The range's end.
  - returns: The number, from min up to max, max excluded.

  Bounds provided in the wrong order are swapped. A range without size returns `min`.
- `wrap`: Returns a value wrapped around into a range, as an angle wraps around a turn.
  - `value`: The value.
  - `min`: The range's start.
  - `max`: The range's end.
  - returns: The value, from min up to max.

  Bounds provided in the wrong order are swapped. A range without size returns `min`.
- `wrapAngle`: Returns an angle wrapped to -π up to π.
  - `angle`: The angle, in radians.
  - returns: The same direction, from -π, included, to π, excluded.
- `snap`: Returns a whole number moved to the nearest multiple of a step, as a place snaps to a grid of tiles.
  - `value`: The number.
  - `step`: The step. With 0 or less, the number remains as it is.
  - returns: The snapped number.

  A number halfway between two multiples moves to the greater.
- `snap`: Returns a value moved to the nearest multiple of a step, as a slider snaps to its marks.
  - `value`: The value.
  - `step`: The step. With 0 or less, the value remains as it is.
  - returns: The snapped value.

  A value halfway between two multiples moves to the greater.
- `pingPong`: Returns a value bounced back and forth between 0 and a length, as a ball between two walls.
  - `value`: The value, of any size.
  - `length`: The far wall. 0 or less returns 0.
  - returns: The bounced value, 0 to length.
- `sign`: Returns a value's sign.
  - `value`: The value.
  - returns: 1 above 0, -1 below 0, and 0 at 0 and for NaN.
- `equals`: Returns whether two values are equal but for rounding.
  - `a`: One value.
  - `b`: The other value.
  - `tolerance`: The most the values may differ by, multiplied by the larger value's size when that size is over 1.
  - returns: True when the values are that close.
- `min`: Returns the lesser of two whole numbers, as an `Int`. `Math.min` returns a `Float`.
  - `a`: One number.
  - `b`: The other number.
  - returns: The lesser.
- `max`: Returns the greater of two whole numbers, as an `Int`. `Math.max` returns a `Float`.
  - `a`: One number.
  - `b`: The other number.
  - returns: The greater.
- `abs`: Returns a whole number's size, as an `Int`. `Math.abs` returns a `Float`.
  - `value`: The number.
  - returns: The number without its sign.
- `isPowerOfTwo`: Returns whether a whole number is a power of two: 1, 2, 4, 8 and on.
  - `value`: The number.
  - returns: True for a power of two. False for 0 and for a number below 0.
- `nextPowerOfTwo`: Returns the least power of two that isn't below a whole number, as a texture's side is rounded up.
  - `value`: The number.
  - returns: The power of two: the number itself when the number is one, 1 for a number below 1, and 1,073,741,824 at most.
- `toRadians`: Returns an angle in degrees as radians.
  - `degrees`: The angle, in degrees.
  - returns: The angle, in radians.
- `toDegrees`: Returns an angle in radians as degrees.
  - `radians`: The angle, in radians.
  - returns: The angle, in degrees.
