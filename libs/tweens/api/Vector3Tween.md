# Vector3Tween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/Vector3Tween.hx`](../src/helix/tweens/Vector3Tween.hx), `import helix.tweens.Vector3Tween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md), [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents a point or a direction moving from one vector to another, in a straight line. `Vector2Tween` and `Vector4Tween` are the same for their vectors.

```haxe
var slide = new Vector3Tween(door.position, open, 1.5, Ease.inOutQuad, door.position);
// each frame
slide.update(dt); // moves door.position
```

```haxe
function new(from:Vector3, to:Vector3, duration:Float, ?ease:Ease, ?out:Vector3)
final from:Vector3
final to:Vector3
final value:Vector3
function append(to:Vector3, duration:Float, ?ease:Ease):Vector3Tween
function appendDelay(seconds:Float):Vector3Tween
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
  // Up, a wait at the top, then down again.
  var lift = new Vector3Tween(bottom, top, 3, Ease.inOutSine, platform.position).appendDelay(1).append(bottom, 3, Ease.inOutSine);
  ```
- `appendDelay`: Adds a wait: the vector stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
