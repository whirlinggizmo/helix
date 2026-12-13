# Vector2Tween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/Vector2Tween.hx`](../src/helix/tweens/Vector2Tween.hx), `import helix.tweens.Vector2Tween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md), [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Represents a point or a direction in 2 dimensions moving from one vector to another, in a straight line.

```haxe
var slide = new Vector2Tween(panel.position, shown, 0.4, Ease.outCubic, panel.position);
// each frame
slide.update(dt); // moves panel.position
```

```haxe
function new(from:Vector2, to:Vector2, duration:Float, ?ease:Ease, ?out:Vector2)
final from:Vector2
final to:Vector2
final value:Vector2
function append(to:Vector2, duration:Float, ?ease:Ease):Vector2Tween
function appendDelay(seconds:Float):Vector2Tween
```

- `new`: Creates a tween of a vector, at its start.
  - `from`: The vector at the start. The tween retains a copy.
  - `to`: The vector at the end. The tween retains a copy.
  - `duration`: The seconds one play lasts, 0 or more.
  - `ease`: Optional. The easing curve; a straight line when omitted.
  - `out`: Optional. The vector each `update` writes, which may be `from` or `to`; a new one when omitted.
- `from`: Gets the vector at the start, the tween's own. Setting its components moves the start.
- `to`: Gets the vector at the end, the tween's own: the first leg's end, where `append` added more legs. Setting its components moves the end, as for a target that moves.
- `value`: Gets the vector each `update` writes: the `out` the tween was created with, or the tween's own.
- `append`: Adds a leg: the vector moves on from where the tween ended before to another vector.
  - `to`: The vector at the leg's end. The tween retains a copy.
  - `duration`: The seconds the leg lasts, 0 or more.
  - `ease`: Optional. The leg's easing curve; a straight line when omitted.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.

  The tween's `duration` grows by the leg's seconds, so a repeat, a yoyo and a seek treat every leg as one play. `from`, `to` and `ease` stay the first leg's.

  ```haxe
  // In from the left, a wait, then out to the right.
  var pass = new Vector2Tween(left, middle, 0.4, Ease.outCubic, banner.position).appendDelay(2).append(right, 0.4, Ease.inCubic);
  ```
- `appendDelay`: Adds a wait: the vector stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
