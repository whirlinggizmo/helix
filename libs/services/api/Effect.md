# Effect

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/Effect.hx`](../src/helix/services/audio/Effect.hx), `import helix.services.audio.Effect;`
Types of other libraries it names: [`import helix.platform.AudioEffect;`](../../platform/api/AudioEffect.md).


Represents an effect on what a group plays (`AudioEffects.add`), until it is removed.

```haxe
var group(default, null):AudioGroup
var settings(default, set):AudioEffect
var bypassed(default, set):Bool
function fadeTo(settings:AudioEffect, seconds:Float, ?done:() -> Void):Void
function remove():Void
```

- `group`: Gets the group whose voices it changes.
- `settings`: Gets or sets the effect's settings, of the same kind as when it was added. A change is ramped over a few milliseconds, so one applied each frame doesn't click. Setting it ends a fade.
  - throws `String`: When set to another kind, or a setting outside its range.
- `bypassed`: Gets or sets a value indicating whether it is off, passing what plays through unchanged while retaining its place and settings. Defaults to false.
- `fadeTo`: Moves its settings to others over some real time. Frequencies move evenly in octaves, and every other setting in a straight line.
  - `settings`: The settings to end at, of the same kind.
  - `seconds`: The fade's length, in real seconds. 0 or less sets them at once.
  - `done`: Optional. Called once they are reached, unless another fade or set settings end the fade first.
  - throws `String`: For another kind, or a setting outside its range.
- `remove`: Removes it from its group. Its members don't change anything after.
