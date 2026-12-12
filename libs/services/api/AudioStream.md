# AudioStream

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/AudioStream.hx`](../src/helix/services/audio/AudioStream.hx), `import helix.services.audio.AudioStream;`

Represents a sound read from its file as it plays (`Audio.stream`), never stored whole. It is played with `Audio.playStream`.

```haxe
var path(default, null):String
var channelCount(default, null):Int
var duration(get, never):Float
```

- `path`: Gets the path it was opened from.
- `channelCount`: Gets the number of channels it plays, 1 (mono) or 2 (stereo), or 0 when the platform can't determine them (`IAudio.getStreamChannelCount`).
- `duration`: Gets the stream's length in seconds, or 0 while it isn't known.
  The length is the platform's (`IAudio.getStreamDuration`), which may arrive later. A stream downloading from a server has its length once the file's start and its last 64 KiB have arrived, which `Assets` fetches first.
