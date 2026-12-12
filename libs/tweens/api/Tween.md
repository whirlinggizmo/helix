# Tween

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/Tween.hx`](../src/helix/tweens/Tween.hx), `import helix.tweens.Tween;`

Represents something that plays over time: a value moving along an easing curve (`EasedTween` and its kinds) or tweens placed in time (`TweenSequence`). An application steps a tween with `update`, or adds the tween to a `Tweens` set or a sequence, which steps it.

A tween's settings are its fields, read at each `update`.

```haxe
var duration(get, never):Float
var delay:Float
var repeatCount:Int
var repeatDelay:Float
var yoyo:Bool
var timeScale:Float
var paused:Bool
var onStart:Null<() -> Void>
var onUpdate:Null<() -> Void>
var onRepeat:Null<() -> Void>
var onComplete:Null<() -> Void>
var time(default, null):Float
var progress(default, null):Float
var reversed(default, null):Bool
var done(default, null):Bool
function update(dt:Float):Void
function play():Void
function reverse():Void
function seek(seconds:Float):Void
function restart():Void
function finish():Void
function cancel():Void
```

- `duration`: Gets the seconds one play lasts: a kind's legs and waits together, or what a sequence's tweens add up to.
- `delay`: Gets or sets the seconds the tween waits before its first play. Defaults to 0.
- `repeatCount`: Gets or sets how many more times the tween plays after the first: 0 when it doesn't repeat, -1 for ever. Defaults to 0.
- `repeatDelay`: Gets or sets the seconds the tween waits before each repeat. Defaults to 0.
- `yoyo`: Gets or sets whether each repeat plays back the way the play before it moved, where otherwise each repeat jumps to the start. Defaults to false.
- `timeScale`: Gets or sets how fast the tween plays: 1 as timed, 2 twice as fast, 0.5 half as fast; 0 or more. Defaults to 1.
- `paused`: Gets or sets whether `update` doesn't move the tween. Defaults to false.
- `onStart`: Gets or sets the function called once, when the first play begins, after `delay`.
- `onUpdate`: Gets or sets the function called after each `update` that moved the tween.
- `onRepeat`: Gets or sets the function called as each repeat begins.
- `onComplete`: Gets or sets the function called when the tween ends: at the end of its last play, or at its start when it plays backwards. `cancel` doesn't call it.
- `time`: Gets the seconds played: 0 at the start, counting each repeat and the wait before each, and not `delay`.
- `progress`: Gets how far through the current play the tween is, 0 to 1.
- `reversed`: Gets a value indicating whether the tween plays backwards (`reverse`).
- `done`: Gets a value indicating whether the tween has ended or was cancelled. `play`, `reverse`, `seek` and `restart` start a done tween again.
- `update`: Steps the tween by some seconds: through its delay, then its plays.
  - `dt`: The seconds to step by, multiplied by `timeScale`. Less than 0 counts as 0.

  Each play ends exactly at its end. Seconds remaining when a play ends pass to the repeat after it. Doesn't do anything when the tween is paused or done, or is placed in a sequence, which steps it.
- `play`: Plays the tween forwards from where it is. A paused tween isn't paused any longer.
- `reverse`: Plays the tween backwards from where it is, back through its repeats to its start. The delay isn't waited again. A paused tween isn't paused any longer.
- `seek`: Jumps the tween to a time, forwards or backwards. Callbacks aren't called for what the jump passes.
  - `seconds`: The time to jump to, as `time` counts it, clamped between 0 and the tween's end.
- `restart`: Moves the tween back to its start, playing forwards, its delay and its repeats to come again. A paused tween isn't paused any longer.
- `finish`: Jumps the tween to the end of its last play and calls `onComplete`, but doesn't call the other callbacks for what the jump passes. A tween that repeats for ever jumps to the end of its current play. Doesn't do anything when the tween is done.
- `cancel`: Stops the tween where it is. The tween is done, and `onComplete` isn't called.
