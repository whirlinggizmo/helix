# helix.services.audio

[Back to the library](README.md)

## Analyser

*class* in [`libs/services/src/helix/services/audio/Analyser.hx`](../src/helix/services/audio/Analyser.hx), `import helix.services.audio.Analyser;`

Represents a reading of what a group plays (`AudioEffects.addAnalyser`), for a level meter or a visualizer, until it is removed.

It reads what was heard at the last `AudioEffects.poll`. Natively that is up to one output block late.

```haxe
var group(default, null):AudioGroup
var frameCount(default, null):Int
var framesPassed(get, never):Float
function getSamples(into:haxe.io.Bytes):Int
function getSpectrum(into:haxe.io.Bytes):Int
function getLevel():Float
function remove():Void
```

- `group`: Gets the group it reads.
- `frameCount`: Gets how many of the latest frames it retains.
- `framesPassed`: Gets how many frames it has read since it was added, so a reader can determine which of the latest are new since its last read.
- `getSamples`: Copies the latest frames heard.
  - `into`: Receives the frames as 32-bit floats, -1 to 1, stereo interleaved, left first, the oldest first. Its length sets how many, up to `frameCount`.
  - returns: The frames copied, fewer than requested until enough have played.
- `getSpectrum`: Measures the latest frames heard by frequency, as Web Audio's `AnalyserNode` does.
  - `into`: Receives the bands as 32-bit floats in decibels, from 0 Hz up to half the output's rate, evenly spaced. Its length sets how many, up to half of `frameCount`.
  - returns: The bands written.
- `getLevel`: Returns how loud the latest frames were, for a level meter.
  - returns: Their root mean square across both channels, 0 (silent) to 1.
- `remove`: Removes it from its group. Its members don't change anything after.

## Audio

*class* in [`libs/services/src/helix/services/audio/Audio.hx`](../src/helix/services/audio/Audio.hx), `import helix.services.audio.Audio;`, implements `IPollable`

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

## AudioData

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

## AudioEffects

*class* in [`libs/services/src/helix/services/audio/AudioEffects.hx`](../src/helix/services/audio/AudioEffects.hx), `import helix.services.audio.AudioEffects;`, implements `IPollable`

Provides effects on what groups play, such as a low pass on the music while the game is paused, and reads what a group plays, for a level meter or a visualizer.

A group's effects apply to every voice in it and in the groups under it. A voice in `music`, under `master`, is heard through music's effects and then master's. Each group's effects are applied in the order they were added. An application constructs it only when it uses effects, so one that doesn't use effects doesn't include any of it. Voices already playing when it is constructed are moved into their groups' effects.

The application calls `poll` once a frame, which steps the fades and delivers what the analysers stored.

```haxe
var effects = new AudioEffects(audio, new WebAudioEffectsAdapter(output));
var muffle = effects.add(music, LowPass(22050, 0.71));
muffle.fadeTo(LowPass(800, 0.71), 0.3); // paused
var meter = effects.addAnalyser(audio.master, 1024);
var level = meter.getLevel();
```

```haxe
function new(audio:Audio, effects:IAudioEffects)
function add(group:AudioGroup, effect:AudioEffect):Effect
function addAnalyser(group:AudioGroup, frameCount:Int):Analyser
function poll():Void
function dispose():Void
```

- `new`: Creates the effects over the platform's, for an audio's groups.
  - `audio`: The audio whose groups receive effects.
  - `effects`: The platform's effects, over the same output as `audio`.
- `add`: Adds an effect at the end of a group's effects.
  - `group`: The group.
  - `effect`: The effect and its settings.
  - returns: The effect.
  - throws `String`: When a setting is outside its range.
- `addAnalyser`: Adds an analyser at the end of a group's effects, which reads what the group plays there.
  - `group`: The group.
  - `frameCount`: How many of the latest frames it retains, a power of two from 32 to 32768. 1024 is about a frame's worth at 60 Hz.
  - returns: The analyser.
  - throws `String`: When the frame count isn't a power of two from 32 to 32768.
- `poll`: Steps the effects' fades and delivers what the analysers stored. The application calls it once a frame.
- `dispose`: Removes every effect and analyser. Every voice is heard without effects again.

## AudioGroup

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

## AudioStream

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

## Effect

*class* in [`libs/services/src/helix/services/audio/Effect.hx`](../src/helix/services/audio/Effect.hx), `import helix.services.audio.Effect;`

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

## SampleQueue

*class* in [`libs/services/src/helix/services/audio/SampleQueue.hx`](../src/helix/services/audio/SampleQueue.hx), `import helix.services.audio.SampleQueue;`

Represents samples played as they are added (`Audio.createSampleQueue`), for sound an application generates as it proceeds.

Samples added ahead of what is heard play back to back without a gap. A queue that runs out continues playing, silent, and resumes when more are added. It has one voice at a time, which plays in a group like any other: its group's volume, mute and fades apply.

```haxe
var queue = audio.createSampleQueue(1, 22050);
queue.queueSamples(tone);
var voice = queue.play(effects);
// each frame, while fewer than a buffer's frames wait:
if (queue.queuedFrameCount < 4096)
	queue.queueSamples(more());
```

```haxe
function queueSamples(samples:haxe.io.Bytes):Void
var queuedFrameCount(get, never):Int
function play(?group:AudioGroup, ?volume:Float = 1.):Voice
function dispose():Void
```

- `queueSamples`: Adds samples to the end of the queue.
  - `samples`: 32-bit float PCM at the queue's rate, -1 to 1, interleaved when stereo.
  - throws `String`: When the queue is disposed.

  They are copied. Samples added while the queue doesn't have a voice wait for `play`. A partial frame at the end is ignored.
- `queuedFrameCount`: Gets how many frames the queue contains that haven't been heard yet; 0 once it is disposed.
- `play`: Starts the queue playing what it contains and what is added to it.
  - `group`: Optional. The group it plays in. Defaults to `Audio.master`.
  - `volume`: Optional. The voice's own volume, 0 to 1, before its groups' volumes apply. Defaults to 1.
  - returns: The voice.
  - throws `String`: When the queue is disposed.

  Playing it again stops its earlier voice and retains its samples. Its voice ends only when stopped, which discards the samples not yet heard. It can't be moved (`Voice.setPosition`).
- `dispose`: Stops its voice and releases the queue and its samples. Ignored once disposed.

## Voice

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
