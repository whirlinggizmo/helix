# AudioData

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/AudioData.hx`](../src/helix/services/audio/AudioData.hx), `import helix.services.audio.AudioData;`

Represents a sound decoded whole and stored as samples (`Audio.load`), or created from samples (`Audio.createAudioData`). It plays at once each time with `Audio.play`.

```haxe
var path(default, null):String
var channelCount(default, null):Int
var duration(default, null):Float
```

- `path`: Gets the path it was loaded from, or "" for data created from samples (`Audio.createAudioData`).
- `channelCount`: Gets the number of channels it plays, 1 (mono) or 2 (stereo).
- `duration`: Gets the sound's length in seconds.
