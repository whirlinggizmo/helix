# EasedTween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/EasedTween.hx`](../src/helix/tweens/EasedTween.hx), `import helix.tweens.EasedTween;`, extends `Tween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md).


Represents a play along an easing curve, from 0 to 1. `FloatTween`, `Vector3Tween` and the other kinds move a value by it, and an application moves a value of its own by `amount`.

```haxe
var grow = new EasedTween(0.5, Ease.outBack);
// each frame
grow.update(dt);
rect.width = Interpolate.lerp(40, 200, grow.amount);
rect.height = Interpolate.lerp(10, 60, grow.amount);
```

```haxe
function new(duration:Float, ?ease:Ease)
var ease:Ease
var amount(default, null):Float
```

- `new`: Creates a tween at its start.
  - `duration`: The seconds one play lasts, 0 or more. A play of 0 seconds jumps to its end.
  - `ease`: Optional. The easing curve, one of `Ease`'s (`Ease.outBounce`) or a function of the application's own (`Ease.of`); a straight line when omitted.
- `ease`: Gets or sets the easing curve: the first leg's, where a kind's `append` added more legs.
- `amount`: Gets how far along the move is, by the easing curve: 0 at the start and 1 at the end. A curve that overshoots (`Ease.outBack`) passes 1 on the way.
  Where a kind's `append` added legs, the amount is the current leg's, by that leg's curve, and 0 during a wait.
