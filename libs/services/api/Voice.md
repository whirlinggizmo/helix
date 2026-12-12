# Voice

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/Voice.hx`](../src/helix/services/audio/Voice.hx), `import helix.services.audio.Voice;`

Represents one playing of a sound's data, a stream or a queue (`Audio.play`, `Audio.playStream`, `SampleQueue.play`), until it ends or is stopped.

Once it has ended, its members don't change anything and `playing` is false.

```haxe
var data(default, null):Null<AudioData>
var stream(default, null):Null<AudioStream>
var group(default, null):AudioGroup
var playing(get, never):Bool
var volume(default, set):Float
var pitch(default, set):Float
var pan(default, set):Float
var paused(default, set):Bool
var position(get, never):Float
function setPosition(seconds:Float):Bool
function fadeTo(volume:Float, seconds:Float, ?done:() -> Void):Void
function stop():Void
```

- `data`: Gets the data it plays (`Audio.play`), or null when it plays a stream or a queue.
- `stream`: Gets the stream it plays (`Audio.playStream`), or null when it plays data or a queue.
- `group`: Gets the group it plays in.
- `playing`: Gets a value indicating whether the voice is playing or paused. It is false once the voice ended or was stopped.
- `volume`: Gets or sets the voice's own volume, 0 to 1, before its groups' volumes apply. Setting it ends a fade.
- `pitch`: Gets or sets the playback rate, which changes pitch and length together. Clamped to 0.25 to 4. Defaults to 1, as recorded.
- `pan`: Gets or sets where the voice is heard, from -1 for left to 1 for right. Clamped to -1 to 1. Defaults to 0, the middle.
- `paused`: Gets or sets a value indicating whether the voice is paused, retaining its place. Defaults to false.
- `position`: Gets how far the voice has played, in seconds from the start of its sound.
  A looping voice returns to 0 at each loop. A queue's voice counts what it has played since it started. It is 0 once the voice has ended.
- `setPosition`: Moves the voice to a position in its sound, playing or paused.
  - `seconds`: The position in seconds from the start, 0 or more.
  - returns: False, without changing anything, when the voice has ended, is a queue's, or can't be moved there.

  A position past the end is clamped to the end, where a voice that doesn't loop ends. A queue's voice can't be moved, and in a page, a stream from a server that doesn't accept range requests can't be moved either.
- `fadeTo`: Fades the voice's own volume to another over some real time, on a curve the ear hears as even (in decibels).
  - `volume`: The volume to end at, 0 to 1.
  - `seconds`: The fade's length, in real seconds. 0 or less sets the volume at once.
  - `done`: Optional. Called once the volume is reached, unless another fade, a set volume or the voice's end occurs first.

  Ignored once the voice has ended.
- `stop`: Stops the voice for good. Ignored once the voice has ended.
