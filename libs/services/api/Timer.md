# Timer

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/time/Timer.hx`](../src/helix/services/time/Timer.hx), `import helix.services.time.Timer;`

Represents a function called after some of the game's time, once (`Time.after`) or repeatedly (`Time.every`).

```haxe
var remaining(default, null):Float
var interval(default, null):Float
var done(default, null):Bool
function cancel():Void
```

- `remaining`: Gets the game's seconds until the next call. It is updated at each `Time.poll`.
- `interval`: Gets the game's seconds between calls for a repeating timer, or 0 for one called once.
- `done`: Gets a value indicating whether the timer won't call its function any more, because it was called once or cancelled.
- `cancel`: Cancels the timer, so its function isn't called again. Ignored once the timer is done.
