# AudioGroup

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/AudioGroup.hx`](../src/helix/services/audio/AudioGroup.hx), `import helix.services.audio.AudioGroup;`

Represents voices whose volume is set together, such as the music or the effects (`Audio.createGroup`).

A voice is heard at its own volume times the volume of its group and of each group above it. It is silent while any of those groups is muted.

```haxe
var parent(default, null):Null<AudioGroup>
var volume(default, set):Float
var muted:Bool
function fadeTo(volume:Float, seconds:Float, ?done:() -> Void):Void
```

- `parent`: Gets the group this one is under, or null for `Audio.master`.
- `volume`: Gets or sets the group's volume, 0 to 1. Defaults to 1. Setting it ends a fade.
- `muted`: Gets or sets a value indicating whether the group's voices are silent. Defaults to false. Their volumes are unchanged.
- `fadeTo`: Fades the group's volume to another over some real time, on a curve the ear hears as even (in decibels).
  - `volume`: The volume to end at, 0 to 1.
  - `seconds`: The fade's length, in real seconds. 0 or less sets the volume at once.
  - `done`: Optional. Called once the volume is reached, unless another fade or a set volume ends the fade first.
