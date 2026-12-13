# QuaternionTween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/QuaternionTween.hx`](../src/helix/tweens/QuaternionTween.hx), `import helix.tweens.QuaternionTween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md), [`import helix.math.Quaternion;`](../../math/api/Quaternion.md).


Represents a rotation turning from one rotation to another, the short way round (`Quaternion.slerp`).

```haxe
var turn = new QuaternionTween(turret.rotation, aimed, 0.8, Ease.inOutCubic, turret.rotation);
// each frame
turn.update(dt); // turns turret.rotation
```

```haxe
function new(from:Quaternion, to:Quaternion, duration:Float, ?ease:Ease, ?out:Quaternion)
final from:Quaternion
final to:Quaternion
final value:Quaternion
function append(to:Quaternion, duration:Float, ?ease:Ease):QuaternionTween
function appendDelay(seconds:Float):QuaternionTween
```

- `new`: Creates a tween of a rotation, at its start.
  - `from`: The rotation at the start. The tween retains a copy.
  - `to`: The rotation at the end. The tween retains a copy.
  - `duration`: The seconds one play lasts, 0 or more.
  - `ease`: Optional. The easing curve; a straight line when omitted.
  - `out`: Optional. The rotation each `update` writes, which may be `from` or `to`; a new one when omitted.
- `from`: Gets the rotation at the start, the tween's own. Setting its components moves the start.
- `to`: Gets the rotation at the end, the tween's own: the first leg's end, where `append` added more legs. Setting its components moves the end, as for a target that moves.
- `value`: Gets the rotation each `update` writes: the `out` the tween was created with, or the tween's own.
- `append`: Adds a leg: the rotation moves on from where the tween ended before to another rotation.
  - `to`: The rotation at the leg's end. The tween retains a copy.
  - `duration`: The seconds the leg lasts, 0 or more.
  - `ease`: Optional. The leg's easing curve; a straight line when omitted.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.

  The tween's `duration` grows by the leg's seconds, so a repeat, a yoyo and a seek treat every leg as one play. `from`, `to` and `ease` stay the first leg's.

  ```haxe
  // To one side, then to the other.
  var sweep = new QuaternionTween(ahead, left, 1, Ease.inOutSine, turret.rotation).append(right, 2, Ease.inOutSine);
  ```
- `appendDelay`: Adds a wait: the rotation stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
