# Audio

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/Audio.hx`](../src/helix/services/audio/Audio.hx), `import helix.services.audio.Audio;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.IAudio;`](../../platform/api/IAudio.md), [`import helix.platform.IAudioDecoder;`](../../platform/api/IAudioDecoder.md), [`import helix.platform.ISystem;`](../../platform/api/ISystem.md).


Provides sounds by path, played as voices in groups whose volumes and fades apply to every voice in them.

A sound is loaded in one of two ways. `load` decodes it whole into `AudioData`, for short sounds played often, and `play` plays it. `stream` opens an `AudioStream`, read as it plays, for music and other long sounds, and `playStream` plays it. `createAudioData` creates data from samples, and `createSampleQueue` a queue that plays samples as they are added. Each playing is a `Voice`. Every group is under `master`.

The application calls `poll` once a frame, which steps the fades and releases voices that ended. A fade proceeds in real time from when it starts, whether or not anything is heard yet. In a page, sound starts with the player's first key, click or tap (`IAudio.running`), so a fade started before then may already have ended.

```haxe
var effects = audio.createGroup();
var music = audio.createGroup();
audio.load("jump.wav", data -> jump = data);
audio.stream("music.ogg", stream -> audio.playStream(stream, music, true, 0).fadeTo(0.5, 2));
audio.play(jump, effects);
audio.master.muted = true;
```

```haxe
function new(output:IAudio, decoder:IAudioDecoder, assets:Assets, system:ISystem)
var master(default, null):AudioGroup
function createGroup(?parent:AudioGroup):AudioGroup
function load(path:String, loaded:AudioData -> Void, ?failed:String -> Void):() -> Void
function stream(path:String, opened:AudioStream -> Void, ?failed:String -> Void):() -> Void
function createAudioData(samples:haxe.io.Bytes, channelCount:Int):AudioData
function createSampleQueue(channelCount:Int, sampleRate:Int):SampleQueue
function play(data:AudioData, ?group:AudioGroup, ?loop:Bool = false, ?volume:Float = 1.):Voice
function playStream(stream:AudioStream, ?group:AudioGroup, ?loop:Bool = false, ?volume:Float = 1.):Voice
function unload(data:AudioData):Void
function unloadStream(stream:AudioStream):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the audio over the platform's output, with `master` as its only group.
  - `output`: The platform's sound output.
  - `decoder`: The platform's decoder, for sounds loaded whole.
  - `assets`: The assets that sounds are located in by path.
  - `system`: The platform's system, whose monotonic time (`getTime`) times the fades.
- `master`: Gets the group that every other group is under. Its volume and `muted` apply to every voice.
- `createGroup`: Creates a group, such as music or effects, with its own volume.
  - `parent`: Optional. The group it is under. Defaults to `master`.
  - returns: The group, at volume 1.
- `load`: Loads a sound whole, so it plays at once each time.
  - `path`: The file's path in `Assets`. The file is WAV, Ogg Vorbis, MP3 or FLAC.
  - `loaded`: Receives the sound's data.
  - `failed`: Optional. Receives why the sound can't be loaded or decoded. When omitted, the failure is logged with the path.
  - returns: The abort: the call's callbacks aren't called after it.

  The file is read through `Assets.load`, decoded, and stored as samples.
- `stream`: Opens a sound to be played as it is read, never stored whole.
  - `path`: The file's path in `Assets`.
  - `opened`: Receives the stream, once enough of it has arrived to start.
  - `failed`: Optional. Receives why the sound can't be located or opened. When omitted, the failure is logged with the path.
  - returns: The abort: the call's callbacks aren't called after it.

  The file is located through `Assets.locate`. A file system's file is read where it is. A server's file is read from its stored copy, or played as it downloads while the copy is stored.
- `createAudioData`: Creates a sound's data from samples, stored whole as loaded data is.
  - `samples`: 32-bit float PCM at 44100 Hz, -1 to 1, interleaved when stereo: the platform's clip format (`IAudio.createClip`).
  - `channelCount`: The channels, 1 (mono) or 2 (stereo).
  - returns: The data, its path "".
  - throws `String`: When channelCount isn't 1 or 2, or the samples don't contain a whole frame.

  The samples are copied. A partial frame at the end is ignored.
- `createSampleQueue`: Creates a queue, which plays samples as they are added to it, at its own rate.
  - `channelCount`: The channels, 1 (mono) or 2 (stereo).
  - `sampleRate`: The samples' rate in frames a second, 8000 to 96000; the platform resamples them.
  - returns: The queue, empty.
  - throws `String`: When channelCount or sampleRate is out of range.
- `play`: Starts a sound's data playing.
  - `data`: The data, from `load` or `createAudioData`.
  - `group`: Optional. The group it plays in. Defaults to `master`.
  - `loop`: Optional. True to play it again from the start each time it ends. Defaults to false.
  - `volume`: Optional. The voice's own volume, 0 to 1, before its groups' volumes apply. Defaults to 1.
  - returns: The voice, which changes or stops the sound.
  - throws `String`: When the data is null or unloaded.
- `playStream`: Starts a stream playing.
  - `stream`: The stream, from `stream`.
  - `group`: Optional. The group it plays in. Defaults to `master`.
  - `loop`: Optional. True to play it again from the start each time it ends. Defaults to false.
  - `volume`: Optional. The voice's own volume, 0 to 1, before its groups' volumes apply. Defaults to 1.
  - returns: The voice, which changes or stops the sound.
  - throws `String`: When the stream is null or unloaded.
- `unload`: Unloads a sound's data. Its voices stop, and the memory that contains it is released.
  - `data`: The data.

  Ignored for data already unloaded.
- `unloadStream`: Unloads a stream. Its voices stop, and the file it is read from is released.
  - `stream`: The stream.

  Ignored for a stream already unloaded.
- `poll`: Steps the fades to the current time and releases the voices that ended.
  Call it once a frame.
- `dispose`: Stops every voice, unloads all data and every stream, and disposes every queue.
  Call it before disposing the output, decoder and `Assets` it was provided.
