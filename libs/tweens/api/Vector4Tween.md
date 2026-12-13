# Vector4Tween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/Vector4Tween.hx`](../src/helix/tweens/Vector4Tween.hx), `import helix.tweens.Vector4Tween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md), [`import helix.math.Vector4;`](../../math/api/Vector4.md).


Represents four numbers moving from one vector to another, each on its own.

```haxe
var warm = new Vector4Tween(new Vector4(1, 1, 1, 1), new Vector4(1, 0.8, 0.6, 1), 2, Ease.inOutSine);
// each frame
warm.update(dt);
material.setColor(warm.value);
```

```haxe
function new(from:Vector4, to:Vector4, duration:Float, ?ease:Ease, ?out:Vector4)
final from:Vector4
final to:Vector4
final value:Vector4
function append(to:Vector4, duration:Float, ?ease:Ease):Vector4Tween
function appendDelay(seconds:Float):Vector4Tween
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
  // To warm, then on to dark.
  var dusk = new Vector4Tween(day, warm, 2, Ease.inOutSine).append(dark, 4);
  ```
- `appendDelay`: Adds a wait: the vector stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
