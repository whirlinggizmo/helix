# Trig

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Trig.hx`](../src/helix/math/Trig.hx), `import helix.math.Trig;`

Provides trigonometry that returns the same bits on every target.

A simulation that must play alike on every target (a recorded run's replay, a lockstep game, physics) uses these in place of `Math`'s, whose last bit differs between targets for some angles. Drawing doesn't require them. Results are within a few ulp of `Math`'s. Angles are in radians, of any size: an angle that continues growing remains as accurate however large it grows. An infinite or NaN angle returns NaN, as do `asin` and `acos` outside -1 to 1.

With `-D helix-math-standard-trig` each function is the standard library's (`Math.sin` and the others), which is faster in a browser. A result's last bit may then differ between targets.

Natively the generated C++ is compiled with `-ffp-contract=off` on GCC and clang, so that fused multiply-adds don't change the rounding.

```haxe
static function sin(x:Float):Float
static function cos(x:Float):Float
static function tan(x:Float):Float
static function cosSin(x:Float, ?out:Vector2):Vector2
static function atan2(y:Float, x:Float):Float
static function asin(x:Float):Float
static function acos(x:Float):Float
```

- `sin`: Returns the sine of an angle.
  - `x`: The angle, in radians.
  - returns: The sine.
- `cos`: Returns the cosine of an angle.
  - `x`: The angle, in radians.
  - returns: The cosine.
- `tan`: Returns the tangent of an angle.
  - `x`: The angle, in radians.
  - returns: The tangent.
- `cosSin`: Returns the cosine and the sine of an angle together, each as `cos` and `sin` return it, for less than the two calls cost.
  - `x`: The angle, in radians.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The cosine in x and the sine in y: the point at the angle on a circle of radius 1.
- `atan2`: Returns the angle of a point from the +x axis, as `Math.atan2` does.
  - `y`: The point's y coordinate.
  - `x`: The point's x coordinate.
  - returns: The angle, in radians, from -π to π.
- `asin`: Returns the angle whose sine is a value.
  - `x`: The sine, from -1 to 1.
  - returns: The angle, in radians, from -π/2 to π/2, or NaN if x is outside -1 to 1.
- `acos`: Returns the angle whose cosine is a value.
  - `x`: The cosine, from -1 to 1.
  - returns: The angle, in radians, from 0 to π, or NaN if x is outside -1 to 1.
