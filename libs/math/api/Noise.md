# Noise

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Noise.hx`](../src/helix/math/Noise.hx), `import helix.math.Noise;`

Provides smooth noise: a number for each point that changes little between near points, the same on every target.

```haxe
var height = Noise.fractal(x * .01, z * .01) * 40; // terrain: hills with detail
var sway = Noise.perlin(time * .5, 0) * 3; // a camera's shake or a flame's flicker
var cloud = Noise.simplex(x * .02, y * .02, time); // a moving cloud layer
var crack = Noise.cellular(x * .1, y * .1); // cells, as stone or water caustics
```

Natively the generated C++ is compiled with `-ffp-contract=off` on GCC and clang, so that fused multiply-adds don't change the rounding.

```haxe
static function perlin(x:Float, y:Float, ?z:Float = 0., ?seed:Int = 0):Float
static function simplex(x:Float, y:Float, ?z:Float = 0., ?seed:Int = 0):Float
static function cellular(x:Float, y:Float, ?z:Float = 0., ?seed:Int = 0):Float
static function fractal(x:Float, y:Float, ?z:Float = 0., ?octaves:Int = 6, ?lacunarity:Float = 2., ?gain:Float = .5, ?seed:Int = 0):Float
```

- `perlin`: Returns Perlin noise at a point.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: Optional. The point's z; defaults to 0, a 2D slice.
  - `seed`: Optional. Selects one noise of 256; defaults to 0.
  - returns: The noise, about -1 to 1.

  The noise is 0 at a point with whole-number coordinates. The noise repeats every 256 along each axis.
- `simplex`: Returns simplex noise at a point. Simplex noise displays less of the grid's directions than `perlin` does.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: Optional. The point's z; defaults to 0, a 2D slice.
  - `seed`: Optional. Selects one noise of 256; defaults to 0.
  - returns: The noise, about -1 to 1.

  The noise repeats every 768 along each axis.
- `cellular`: Returns cellular (Worley) noise at a point: the distance to the nearest of points scattered one to a unit cell.
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: Optional. The point's z; defaults to 0, a 2D slice.
  - `seed`: Optional. Selects one scatter of 256; defaults to 0.
  - returns: The distance, 0 at a scattered point.

  The scatter repeats every 256 along each axis.
- `fractal`: Returns Perlin noise summed over octaves, each finer and fainter than the last (fractal Brownian motion).
  - `x`: The point's x.
  - `y`: The point's y.
  - `z`: Optional. The point's z; defaults to 0, a 2D slice.
  - `octaves`: Optional. How many layers are summed; defaults to 6.
  - `lacunarity`: Optional. How much finer each octave is than the last; defaults to 2.
  - `gain`: Optional. How much fainter each octave is than the last; defaults to 0.5.
  - `seed`: Optional. Selects one noise of 256; defaults to 0.
  - returns: The sum: mostly within -1 to 1 at the default gain, and at most the octaves' sizes added up, 1.97 at the defaults.
