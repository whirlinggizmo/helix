# FloatTween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/FloatTween.hx`](../src/helix/tweens/FloatTween.hx), `import helix.tweens.FloatTween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md).


Represents a number moving from one value to another.

```haxe
var zoom = new FloatTween(1, 2, 0.3, Ease.outCubic);
// each frame
zoom.update(dt);
camera.zoom = zoom.value;
```

```haxe
function new(from:Float, to:Float, duration:Float, ?ease:Ease)
var from:Float
var to:Float
var value(get, never):Float
function append(to:Float, duration:Float, ?ease:Ease):FloatTween
function appendDelay(seconds:Float):FloatTween
```

- `new`: Creates a tween of a number, at its start.
  - `from`: The value at the start.
  - `to`: The value at the end.
  - `duration`: The seconds one play lasts, 0 or more.
  - `ease`: Optional. The easing curve; a straight line when omitted.
- `from`: Gets or sets the value at the start.
- `to`: Gets or sets the value at the end: the first leg's end, where `append` added more legs.
- `value`: Gets the value now: `from` until the tween starts, and the last leg's end once the tween ends.
- `append`: Adds a leg: the value moves on from where the tween ended before to another value.
  - `to`: The value at the leg's end.
  - `duration`: The seconds the leg lasts, 0 or more.
  - `ease`: Optional. The leg's easing curve; a straight line when omitted.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.

  The tween's `duration` grows by the leg's seconds, so a repeat, a yoyo and a seek treat every leg as one play. `from`, `to` and `ease` stay the first leg's.

  ```haxe
  // Across in 2 seconds, a second's wait, back in 2 and a second's wait, for ever.
  var x = new FloatTween(-4, 4, 2, Ease.outBounce).appendDelay(1).append(-4, 2, Ease.inOutSine).appendDelay(1);
  x.repeatCount = -1;
  // each frame
  x.update(dt);
  ball.x = x.value;
  ```
- `appendDelay`: Adds a wait: the value stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
