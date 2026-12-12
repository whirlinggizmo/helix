# Tweens

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/Tweens.hx`](../src/helix/tweens/Tweens.hx), `import helix.tweens.Tweens;`

Provides a set of tweens stepped together. A tween is removed from the set when it is done, so an application can add one without retaining it.

```haxe
var tweens = new Tweens();
var pop = tweens.add(new Vector3Tween(coin.position, hud, 0.6, Ease.inBack, coin.position));
pop.onComplete = () -> score++;
// each frame
tweens.update(dt);
```

```haxe
function new()
var tweenCount(get, never):Int
function add(tween:T):T
function update(dt:Float):Void
function cancelAll():Void
```

- `new`: Creates an empty set.
- `tweenCount`: Gets how many tweens the set contains.
- `add`: Adds a tween to the set. A tween added during `update` is first stepped by the next `update`.
  - `tween`: The tween, of any kind, or a sequence.
  - returns: The tween.
  - throws `String`: A tween placed in a sequence, which the sequence steps.
- `update`: Steps each tween by some seconds, in the order added, and removes the ones that are done.
  - `dt`: The seconds to step by.
- `cancelAll`: Cancels every tween in the set and empties the set.
