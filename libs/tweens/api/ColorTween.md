# ColorTween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/ColorTween.hx`](../src/helix/tweens/ColorTween.hx), `import helix.tweens.ColorTween;`, extends `EasedTween`
Types of other libraries it names: [`import helix.math.Ease;`](../../math/api/Ease.md).


Represents a color fading from one color to another, each of its four channels on its own.

The colors are integers of four bytes in any one order (0xAARRGGBB as helix-math's `Color` stores them, or another), the same order for all three.

```haxe
var flash = new ColorTween(0xffffffff, 0xffff0000, 0.2, Ease.outQuad);
// each frame
flash.update(dt);
sprite.tint = flash.value;
```

```haxe
function new(from:Int, to:Int, duration:Float, ?ease:Ease)
var from:Int
var to:Int
var value(get, never):Int
function append(to:Int, duration:Float, ?ease:Ease):ColorTween
function appendDelay(seconds:Float):ColorTween
```

- `new`: Creates a tween of a color, at its start.
  - `from`: The color at the start.
  - `to`: The color at the end.
  - `duration`: The seconds one play lasts, 0 or more.
  - `ease`: Optional. The easing curve; a straight line when omitted.
- `from`: Gets or sets the color at the start.
- `to`: Gets or sets the color at the end: the first leg's end, where `append` added more legs.
- `value`: Gets the color now, its channels rounded and clamped to 0 to 255 where the easing curve overshoots.
- `append`: Adds a leg: the color fades on from where the tween ended before to another color.
  - `to`: The color at the leg's end.
  - `duration`: The seconds the leg lasts, 0 or more.
  - `ease`: Optional. The leg's easing curve; a straight line when omitted.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.

  The tween's `duration` grows by the leg's seconds, so a repeat, a yoyo and a seek treat every leg as one play. `from`, `to` and `ease` stay the first leg's.

  ```haxe
  // To red, a wait, then back to white.
  var flash = new ColorTween(0xffffffff, 0xffff0000, 0.1).appendDelay(0.2).append(0xffffffff, 0.5, Ease.outQuad);
  ```
- `appendDelay`: Adds a wait: the color stays where the tween ended before, for some seconds.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This tween.
  - throws `String`: A tween placed in a sequence, which fixed the tween's time when placed.
