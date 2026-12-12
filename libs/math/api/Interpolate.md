# Interpolate

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Interpolate.hx`](../src/helix/math/Interpolate.hx), `import helix.math.Interpolate;`

Provides interpolation: between numbers and angles, along spline pieces, easing curves, smoothing, stepping and easing toward a target. `MathTools` clamps, wraps and snaps a number.

The easing curves are Robert Penner's, each family in three: `easeIn...` starts slow, `easeOut...` ends slow, `easeInOut...` does both. Each accepts a fraction from 0 to 1 and returns 0 at 0 and 1 at 1; back and elastic go past 0 and 1 on their way. The sine family uses `Trig`, so it is the same on every target; the expo and elastic families use `Math.pow`, whose last bit can differ between targets. `Ease` has each curve as a value (`Ease.outCubic`), for a tween or another call to accept.

`damp` and `dampAngle` use `Math.exp`, whose last bit can differ between targets, so a simulation that must replay alike on every target uses `moveToward` or its own integer math instead. Angles are in radians.

```haxe
static function lerp(a:Float, b:Float, t:Float):Float
static function inverseLerp(a:Float, b:Float, value:Float):Float
static function remap(value:Float, fromA:Float, fromB:Float, toA:Float, toB:Float):Float
static function smoothStep(t:Float):Float
static function smootherStep(t:Float):Float
static function lerpAngle(a:Float, b:Float, t:Float):Float
static function moveToward(value:Float, target:Float, step:Float):Float
static function rotateToward(angle:Float, target:Float, step:Float):Float
static function damp(value:Float, target:Float, rate:Float, dt:Float):Float
static function dampAngle(value:Float, target:Float, rate:Float, dt:Float):Float
static function hermite(from:Float, fromTangent:Float, to:Float, toTangent:Float, t:Float):Float
static function catmullRom(p0:Float, p1:Float, p2:Float, p3:Float, t:Float):Float
static function bSpline(p0:Float, p1:Float, p2:Float, p3:Float, t:Float):Float
static function quadraticBezier(p0:Float, p1:Float, p2:Float, t:Float):Float
static function cubicBezier(p0:Float, p1:Float, p2:Float, p3:Float, t:Float):Float
static function easeInSine(t:Float):Float
static function easeOutSine(t:Float):Float
static function easeInOutSine(t:Float):Float
static function easeInQuad(t:Float):Float
static function easeOutQuad(t:Float):Float
static function easeInOutQuad(t:Float):Float
static function easeInCubic(t:Float):Float
static function easeOutCubic(t:Float):Float
static function easeInOutCubic(t:Float):Float
static function easeInQuart(t:Float):Float
static function easeOutQuart(t:Float):Float
static function easeInOutQuart(t:Float):Float
static function easeInQuint(t:Float):Float
static function easeOutQuint(t:Float):Float
static function easeInOutQuint(t:Float):Float
static function easeInExpo(t:Float):Float
static function easeOutExpo(t:Float):Float
static function easeInOutExpo(t:Float):Float
static function easeInCirc(t:Float):Float
static function easeOutCirc(t:Float):Float
static function easeInOutCirc(t:Float):Float
static function easeInBack(t:Float):Float
static function easeOutBack(t:Float):Float
static function easeInOutBack(t:Float):Float
static function easeInElastic(t:Float):Float
static function easeOutElastic(t:Float):Float
static function easeInOutElastic(t:Float):Float
static function easeInBounce(t:Float):Float
static function easeOutBounce(t:Float):Float
static function easeInOutBounce(t:Float):Float
```

- `lerp`: Returns the value a fraction of the way from one number to another.
  - `a`: The value at 0.
  - `b`: The value at 1.
  - `t`: The fraction.
  - returns: a + (b - a) * t.

  A fraction outside 0 to 1 extends past the ends.
- `inverseLerp`: Returns how far a value lies from one number to another, as a fraction.
  - `a`: The value at 0.
  - `b`: The value at 1.
  - `value`: The value.
  - returns: The fraction: 0 at a, 1 at b, past them beyond; 0 when a and b are equal.
- `remap`: Returns a value moved from one range to another, at the same fraction of the way along.
  - `value`: The value.
  - `fromA`: The first range's start.
  - `fromB`: The first range's end.
  - `toA`: The second range's start.
  - `toB`: The second range's end.
  - returns: The value in the second range.
- `smoothStep`: Returns a fraction clamped to 0 to 1 and smoothed, slow at both ends.
  - `t`: The fraction.
  - returns: 3t² - 2t³ of the clamped fraction.
- `smootherStep`: Returns a fraction clamped to 0 to 1 and smoothed more than `smoothStep` smooths: speed and acceleration are 0 at both ends.
  - `t`: The fraction.
  - returns: 6t⁵ - 15t⁴ + 10t³ of the clamped fraction.
- `lerpAngle`: Returns the angle a fraction of the way from one angle to another, the short way round.
  - `a`: The angle at 0, in radians.
  - `b`: The angle at 1, in radians.
  - `t`: The fraction.
  - returns: The angle, in radians, not wrapped.
- `moveToward`: Returns a value moved toward a target by at most a step.
  - `value`: The value.
  - `target`: The target.
  - `step`: The most it moves.
  - returns: The moved value.

  It reaches the target exactly. With a step of 0 or less, the value remains unchanged.
- `rotateToward`: Returns an angle turned toward a target by at most a step, the short way round.
  - `angle`: The angle, in radians.
  - `target`: The angle to turn toward, in radians.
  - `step`: The most the angle turns, in radians.
  - returns: The turned angle, in radians, not wrapped.

  The angle reaches the target's direction and stops there. With a step of 0 or less, the angle remains unchanged.
- `damp`: Returns a value eased toward a target over a time step, the same at any frame rate.
  - `value`: The value.
  - `target`: The target.
  - `rate`: How fast it closes the gap, per second.
  - `dt`: The time step, in seconds.
  - returns: The eased value.

  Each step closes 1 - e^(-rate * dt) of the gap, so the value approaches the target without reaching it exactly. With a rate or time step of 0 or less, the value remains unchanged.
- `dampAngle`: Returns an angle eased toward a target angle over a time step, the short way round, as `damp` does.
  - `value`: The angle, in radians.
  - `target`: The target angle, in radians.
  - `rate`: How fast it closes the gap, per second.
  - `dt`: The time step, in seconds.
  - returns: The eased angle, in radians, not wrapped.
- `hermite`: Returns the value on a curve from one value to another, the curve departing and arriving at two slopes (a cubic Hermite curve), on one axis.
  - `from`: The value at 0.
  - `fromTangent`: The slope departing `from`.
  - `to`: The value at 1.
  - `toTangent`: The slope arriving at `to`.
  - `t`: How far along, 0 to 1.
  - returns: The value.
- `catmullRom`: Returns a point on a piece of a uniform Catmull-Rom spline, which passes through the middle two of four points, on one axis.
  - `p0`: The first point, which steers the piece.
  - `p1`: The piece's start.
  - `p2`: Its end.
  - `p3`: The fourth point, which steers it.
  - `t`: How far along, 0 at the start to 1 at the end.
  - returns: The point.

  Each axis of a 2D or 3D point is requested in turn.
- `bSpline`: Returns a point on a piece of a uniform cubic B-spline, which passes near the middle two of four points, on one axis.
  - `p0`: The first point.
  - `p1`: The second, near the piece's start.
  - `p2`: The third, near its end.
  - `p3`: The fourth.
  - `t`: How far along, 0 at the start to 1 at the end.
  - returns: The point.
- `quadraticBezier`: Returns a point on a quadratic Bezier curve, on one axis.
  - `p0`: The start.
  - `p1`: The control point.
  - `p2`: The end.
  - `t`: How far along, 0 at the start to 1 at the end.
  - returns: The point.
- `cubicBezier`: Returns a point on a cubic Bezier curve, on one axis.
  - `p0`: The start.
  - `p1`: The start's control point.
  - `p2`: The end's control point.
  - `p3`: The end.
  - `t`: How far along, 0 at the start to 1 at the end.
  - returns: The point.
- `easeInSine`: Returns a fraction eased slow at the start: a quarter sine wave.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutSine`: Returns a fraction eased slow at the end: a quarter sine wave.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutSine`: Returns a fraction eased slow at both ends: a quarter sine wave.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInQuad`: Returns a fraction eased slow at the start: t squared.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutQuad`: Returns a fraction eased slow at the end: t squared.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutQuad`: Returns a fraction eased slow at both ends: t squared.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInCubic`: Returns a fraction eased slow at the start: t cubed.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutCubic`: Returns a fraction eased slow at the end: t cubed.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutCubic`: Returns a fraction eased slow at both ends: t cubed.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInQuart`: Returns a fraction eased slow at the start: t to the fourth.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutQuart`: Returns a fraction eased slow at the end: t to the fourth.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutQuart`: Returns a fraction eased slow at both ends: t to the fourth.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInQuint`: Returns a fraction eased slow at the start: t to the fifth.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutQuint`: Returns a fraction eased slow at the end: t to the fifth.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutQuint`: Returns a fraction eased slow at both ends: t to the fifth.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInExpo`: Returns a fraction eased slow at the start: two to the power of t.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutExpo`: Returns a fraction eased slow at the end: two to the power of t.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutExpo`: Returns a fraction eased slow at both ends: two to the power of t.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInCirc`: Returns a fraction eased slow at the start: a quarter circle.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutCirc`: Returns a fraction eased slow at the end: a quarter circle.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutCirc`: Returns a fraction eased slow at both ends: a quarter circle.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInBack`: Returns a fraction eased slow at the start: pulling back a tenth before it proceeds.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutBack`: Returns a fraction eased slow at the end: pulling back a tenth before it proceeds.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutBack`: Returns a fraction eased slow at both ends: pulling back a tenth before it proceeds.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInElastic`: Returns a fraction eased slow at the start: springing past its end and back.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutElastic`: Returns a fraction eased slow at the end: springing past its end and back.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutElastic`: Returns a fraction eased slow at both ends: springing past its end and back.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInBounce`: Returns a fraction eased slow at the start: bouncing to rest.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeOutBounce`: Returns a fraction eased slow at the end: bouncing to rest.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
- `easeInOutBounce`: Returns a fraction eased slow at both ends: bouncing to rest.
  - `t`: The fraction, 0 to 1.
  - returns: The eased fraction, 0 at 0 and 1 at 1.
