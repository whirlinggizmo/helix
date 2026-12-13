# Vector2CurveTween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/Vector2CurveTween.hx`](../src/helix/tweens/Vector2CurveTween.hx), `import helix.tweens.Vector2CurveTween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Curve;`](../../math/api/Curve.md), [`import helix.math.Ease;`](../../math/api/Ease.md), [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Represents a point moving along a curve in 2 dimensions (`helix.math.Curve`): through points, along Bézier pieces or straight from point to point.

The point moves at a steady speed along the curve's length, which the easing curve then shapes. `from` and `to` choose a part of the curve to move along.

```haxe
var swoop = new Vector2CurveTween(Curve.through([40, 300, 200, 80, 360, 300]), 1.5, Ease.inOutQuad, bird.position);
// each frame
swoop.update(dt); // moves bird.position along the curve
bird.rotation = Math.atan2(swoop.direction.y, swoop.direction.x);
```

```haxe
function new(curve:Curve, duration:Float, ?ease:Ease, ?out:Vector2)
final curve:Curve
var from:Float
var to:Float
final value:Vector2
final direction:Vector2
function append(to:Float, duration:Float, ?ease:Ease):Vector2CurveTween
function appendDelay(seconds:Float):Vector2CurveTween
```

- `new`: Creates a tween along a curve, at the curve's start.
  - `curve`: The curve, in 2 dimensions. The tween retains the curve itself.
  - `duration`: The seconds one play lasts, 0 or more.
  - `ease`: Optional. The easing curve; a straight line when omitted.
  - `out`: Optional. The vector each `update` writes; a new one when omitted.
  - throws `String`: A curve in 3 dimensions.
- `curve`: Gets the curve the point moves along.
- `from`: Gets or sets where along the curve the point starts, as a fraction of the curve's length: 0 for the curve's start, 1 for its end. Defaults to 0.
- `to`: Gets or sets where along the curve the point ends, as a fraction of the curve's length: the first leg's end, where `append` added more legs. A fraction less than `from` moves the point back along the curve. Defaults to 1.
- `value`: Gets the vector each `update` writes: the `out` the tween was created with, or the tween's own.
  A place before the curve's start or past its end, by `from`, `to` or an easing curve that overshoots, is clamped at that end of an open curve and continues round a closed one.
- `direction`: Gets the way the curve heads at `value`, of length 1, which each `update` writes. It is the curve's own heading, whichever way the point moves.
- `append`: Adds a leg: the point moves on from where the tween ended before to another place along the curve.
  - `to`: Where along the curve the leg ends, as a fraction of the curve's length. A fraction less than the leg's start moves the point back along the curve.
  - `duration`: The seconds the leg lasts, 0 or more.
  - `ease`: Optional. The leg's easing curve; a straight line when omitted.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.

  The tween's `duration` grows by the leg's seconds, so a repeat, a yoyo and a seek treat every leg as one play. `from`, `to` and `ease` stay the first leg's.

  ```haxe
  // Half way along, a wait, then on to the end.
  var walk = new Vector2CurveTween(path, 4, guard.position);
  walk.to = 0.5;
  walk.appendDelay(2).append(1, 4);
  ```
- `appendDelay`: Adds a wait: the point stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
