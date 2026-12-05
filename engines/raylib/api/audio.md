# raudio: sound

[Back to the library](README.md)


```haxe
static function InitAudioDevice():Void
static function CloseAudioDevice():Void
static function IsAudioDeviceReady():Bool
static function SetMasterVolume(volume:Float):Void
static function GetMasterVolume():Float
static function LoadWave(fileName:String):Wave
static function IsWaveValid(wave:Wave):Bool
static function UnloadWave(wave:Wave):Void
static function WaveCopy(wave:Wave):Wave
static function WaveCrop(wave:Wave, initFrame:Int, finalFrame:Int):Void
static function WaveFormat(wave:Wave, sampleRate:Int, sampleSize:Int, channels:Int):Void
static function LoadWaveSamples(wave:Wave):Array<Float>
static function UnloadWaveSamples(samples:Array<Float>):Void
static function LoadSound(fileName:String):Sound
static function LoadSoundFromWave(wave:Wave):Sound
static function LoadSoundAlias(source:Sound):Sound
static function UnloadSound(sound:Sound):Void
static function UnloadSoundAlias(alias:Sound):Void
static function IsSoundValid(sound:Sound):Bool
static function UpdateSound(sound:Sound, data:haxe.io.Bytes, sampleCount:Int):Void
static function PlaySound(sound:Sound):Void
static function StopSound(sound:Sound):Void
static function PauseSound(sound:Sound):Void
static function ResumeSound(sound:Sound):Void
static function IsSoundPlaying(sound:Sound):Bool
static function SetSoundVolume(sound:Sound, volume:Float):Void
static function SetSoundPitch(sound:Sound, pitch:Float):Void
static function SetSoundPan(sound:Sound, pan:Float):Void
static function LoadMusicStream(fileName:String):Music
static function LoadMusicStreamFromMemory(fileType:String, data:haxe.io.Bytes, dataSize:Int):Music
static function IsMusicValid(music:Music):Bool
static function UnloadMusicStream(music:Music):Void
static function PlayMusicStream(music:Music):Void
static function IsMusicStreamPlaying(music:Music):Bool
static function UpdateMusicStream(music:Music):Void
static function StopMusicStream(music:Music):Void
static function PauseMusicStream(music:Music):Void
static function ResumeMusicStream(music:Music):Void
static function SeekMusicStream(music:Music, position:Float):Void
static function SetMusicVolume(music:Music, volume:Float):Void
static function SetMusicPitch(music:Music, pitch:Float):Void
static function SetMusicPan(music:Music, pan:Float):Void
static function GetMusicTimeLength(music:Music):Float
static function GetMusicTimePlayed(music:Music):Float
static function LoadAudioStream(sampleRate:Int, sampleSize:Int, channels:Int):AudioStream
static function IsAudioStreamValid(stream:AudioStream):Bool
static function UnloadAudioStream(stream:AudioStream):Void
static function UpdateAudioStream(stream:AudioStream, data:haxe.io.Bytes, frameCount:Int):Void
static function IsAudioStreamProcessed(stream:AudioStream):Bool
static function PlayAudioStream(stream:AudioStream):Void
static function PauseAudioStream(stream:AudioStream):Void
static function ResumeAudioStream(stream:AudioStream):Void
static function IsAudioStreamPlaying(stream:AudioStream):Bool
static function StopAudioStream(stream:AudioStream):Void
static function SetAudioStreamVolume(stream:AudioStream, volume:Float):Void
static function SetAudioStreamPitch(stream:AudioStream, pitch:Float):Void
static function SetAudioStreamPan(stream:AudioStream, pan:Float):Void
static function SetAudioStreamBufferSizeDefault(size:Int):Void
static function SetAudioStreamCallback(stream:AudioStream, callback:Null<(bufferData:haxe.io.Bytes, frames:Int) -> Void>):Void
static macro function ExportWave(wave:Wave, fileName:String):Bool
static macro function ExportWaveAsCode(wave:Wave, fileName:String):Bool
static macro function LoadWaveAsync(fileName:String, loaded:Wave -> Void, ?failed:String -> Void):Void
static macro function LoadWaveFromMemoryAsync(fileType:String, fileData:haxe.io.Bytes, dataSize:Int, loaded:Wave -> Void, ?failed:String -> Void):Void
```

- `InitAudioDevice`: Opens the audio output, with helix-services' `Audio` over it.
  Sound may wait to play until a first key press, click or tap.

  Doesn't do anything when the output is already open.
- `CloseAudioDevice`: Closes the audio output, stopping and unloading every sound.
  Doesn't do anything when the output isn't open.
- `IsAudioDeviceReady`: Returns whether the audio output is open.
  - returns: True after `InitAudioDevice`, where the platform has an output.
- `SetMasterVolume`: Sets the volume of every sound.
  - `volume`: 0 (silent) to 1.

  Ignored before `InitAudioDevice`.
- `GetMasterVolume`: Returns the volume of every sound.
  - returns: 0 (silent) to 1, or 1 before `InitAudioDevice`.
- `LoadWave`: Loads a wave from a sound file: WAV, Ogg Vorbis, MP3 or QOA.
  - `fileName`: The file.
  - returns: The wave, the application's until `UnloadWave`.

  A file ensured (`EnsureAssetAsync`, `helix.raylib.extras.Assets`) loads at once, a copy of the wave its ensure decoded. Natively any other file is read and decoded during the call. In a page it can't be, as the browser decodes only asynchronously: the load logs why and returns an empty wave, as raylib's load of a missing file does. See `LoadWaveAsync` for loading it asynchronously.
- `IsWaveValid`: Returns whether a wave contains samples.
  - `wave`: The wave.
  - returns: True when it has data, frames, a rate, a sample size and channels.
- `UnloadWave`: Frees a wave's samples, leaving its `data` null.
  - `wave`: The wave.
- `WaveCopy`: Returns a copy of a wave, with samples of its own.
  - `wave`: The wave.
  - returns: The copy.
- `WaveCrop`: Crops a wave to a range of its frames, from `initFrame` up to `finalFrame`, not including it.
  - `wave`: The wave, changed in place.
  - `initFrame`: The first frame retained.
  - `finalFrame`: The frame after the last one retained, at most `frameCount`.

  A range outside the wave, or an empty one, doesn't change anything and logs a warning.
- `WaveFormat`: Converts a wave's samples to another rate, sample size and channel count, as raylib's does through miniaudio.
  - `wave`: The wave, changed in place.
  - `sampleRate`: The frames a second.
  - `sampleSize`: The bits in a sample: 8, 16 or 32.
  - `channels`: The number of channels.

  The conversion:

  - turns integers to floats and back without dithering.
  - mixes channels by miniaudio's standard speaker layouts.
  - changes the rate by miniaudio's linear resampler, low-pass filtered.

  A wave that can't be converted is unchanged, and a warning is logged.
- `LoadWaveSamples`: Returns a wave's samples as numbers from -1 to 1, as raylib's does.
  - `wave`: The wave.
  - returns: `frameCount * channels` samples, interleaved.

  Each sample size maps as:

  - 8-bit: less 128, over 128.
  - 16-bit: over 32768.
  - 32-bit: unchanged.
  - any other size: 0.
- `UnloadWaveSamples`: Frees samples `LoadWaveSamples` returned.
  - `samples`: The samples.

  Doesn't do anything, as there isn't anything to free.
- `LoadSound`: Loads and decodes a sound file, ready to play: WAV, Ogg Vorbis, MP3 or QOA. `InitAudioDevice` must be called first.
  - `fileName`: The file.
  - returns: The sound, the application's until `UnloadSound`.

  A file ensured (`EnsureAssetAsync`, `helix.raylib.extras.Assets`), or loaded before, loads at once. Natively any other file is read and decoded during the call. In a page it can't be, as the browser decodes only asynchronously: the load logs why and returns a sound that doesn't play, as raylib's load of a missing file does. See `LoadSoundAsync` for loading it asynchronously.
- `LoadSoundFromWave`: Returns a sound created from a wave, ready to play at once.
  - `wave`: The wave. It is unchanged, and may be unloaded after.
  - returns: The sound, or one that isn't valid (`IsSoundValid`) when the wave doesn't have samples or can't be converted.

  `InitAudioDevice` must be called first.

  The samples are converted to 32-bit floats at 44100 Hz. A wave with 1 or 2 channels retains them, and one with more is mixed to 2.
- `LoadSoundAlias`: Returns an alias that plays another sound's samples with its own volume, pitch, pan and voice, as raylib's does.
  - `source`: The sound whose samples it plays.
  - returns: The alias, or one that isn't valid when the source isn't loaded.

  Doesn't use any memory for samples of its own. Retains a reference to its source's samples, so it plays on after the source is unloaded; they're freed when the last retained reference, a load or an alias, is released.
- `UnloadSound`: Frees a sound, stopping it.
  - `sound`: The sound.

  Releases the sound's reference to its samples; they're freed when the last retained reference, a load or an alias, is released:

  - a sound loaded from a file: its load's reference to the file's decoded sound.
  - a sound created from a wave: its own reference to its samples.
  - an alias: as `UnloadSoundAlias` releases it.

  Its aliases play on.
- `UnloadSoundAlias`: Frees an alias, stopping it, and releases its reference to its source's samples. They're freed when it retained the last.
  - `alias`: The alias.
- `IsSoundValid`: Returns whether a sound is loaded.
  - `sound`: The sound.
  - returns: True once it is decoded or created, until it is unloaded.
- `UpdateSound`: Writes new samples over the start of a sound and stops it, as raylib's does.
  - `sound`: The sound, or one of its aliases.
  - `data`: 32-bit float samples at 44100 Hz in the sound's channels (a wave's channels, when 1 or 2), interleaved.
  - `sampleCount`: How many frames to write, at most the sound's `frameCount`. The frames after them retain their samples; for a sound loaded from a file, whose samples aren't retained, they are silent.

  The sound's length is unchanged. Its aliases play the new samples.
- `PlaySound`: Plays a sound from its start, restarting it when it is already playing.
  - `sound`: The sound.

  A sound still decoding starts once decoded, once for each play requested meanwhile.

  Ignored before `InitAudioDevice`, and once the sound is unloaded.
- `StopSound`: Stops a sound.
  - `sound`: The sound.
- `PauseSound`: Pauses a sound where it is.
  - `sound`: The sound.
- `ResumeSound`: Resumes a paused sound.
  - `sound`: The sound.
- `IsSoundPlaying`: Returns whether a sound is playing.
  - `sound`: The sound.
  - returns: True while it plays. False while it is paused, as raylib's is.
- `SetSoundVolume`: Sets a sound's volume, for the play under way and the next.
  - `sound`: The sound.
  - `volume`: 0 (silent) to 1.
- `SetSoundPitch`: Sets a sound's pitch, for the play under way and the next, speeding or slowing the sound with it.
  - `sound`: The sound.
  - `pitch`: 1 for as recorded, 2 an octave up.

  The pitch is absolute, whatever was set before, so 1 sets the sound back to as recorded.

  Clamped to 0.25 to 4, the platform's range.
- `SetSoundPan`: Sets where a sound is heard, for the play under way and the next.
  - `sound`: The sound.
  - `pan`: 0 for left, 0.5 the middle, 1 for right.

  The range is raylib 5.5's, 0 to 1 with 0.5 the middle and 1 the right.
- `LoadMusicStream`: Opens a music file to play as it is read: WAV, Ogg Vorbis, MP3 or QOA. `InitAudioDevice` must be called first.
  - `fileName`: The file.
  - returns: The music, the application's until `UnloadMusicStream`.

  Natively the file is opened during the call. In a page, a file ensured (`EnsureAssetAsync`, `helix.raylib.extras.Assets`) produces its music at once, ready to play as soon as its stream has opened, within a frame or two: `IsMusicValid` is true once it has. A file not ensured logs why and produces music that doesn't play, as raylib's load of a missing file does. See `LoadMusicStreamAsync` for opening it asynchronously.
- `LoadMusicStreamFromMemory`: Returns music opened from a file's bytes, to be played as it is read.
  - `fileType`: The file's extension, such as ".ogg": Ogg Vorbis, MP3 or WAV.
  - `data`: The file's bytes; they are retained until the music is unloaded.
  - `dataSize`: How many of them.
  - returns: The music.

  `InitAudioDevice` must be called first.

  A FLAC file (".flac" or ".FLAC") is refused. The music is invalid, and "STREAM: Data format not supported" is logged.
- `IsMusicValid`: Returns whether music is open, or still opening.
  - `music`: The music.
  - returns: False once its file couldn't be opened, or once it is unloaded.
- `UnloadMusicStream`: Stops music and closes it.
  - `music`: The music.
- `PlayMusicStream`: Plays music from its start, or from where `SeekMusicStream` moved it, looping while its `looping` is true.
  - `music`: The music.

  Music still opening starts once it opens.
- `IsMusicStreamPlaying`: Returns whether music is playing, or will once it opens.
  - `music`: The music.
  - returns: True while it plays. False while it is paused, as raylib's is.
- `UpdateMusicStream`: Doesn't do anything, as the stream feeds itself.
  - `music`: The music.

  Music that doesn't loop is heard to its last sample, and stops then.
- `StopMusicStream`: Stops music, so its next play starts from its beginning.
  - `music`: The music.
- `PauseMusicStream`: Pauses music where it is.
  - `music`: The music.
- `ResumeMusicStream`: Resumes paused music.
  - `music`: The music.
- `SeekMusicStream`: Moves music to a position.
  - `music`: The music.
  - `position`: The position, in seconds from its start, clamped to 0 or more.

  Music not playing starts there when next played.

  Music streamed from a server moves only as far as the server's range requests reach.
- `SetMusicVolume`: Sets music's volume.
  - `music`: The music.
  - `volume`: 0 (silent) to 1.
- `SetMusicPitch`: Sets music's pitch, absolute whatever was set before, as `SetSoundPitch` sets a sound's.
  - `music`: The music.
  - `pitch`: 1 for as recorded.

  Clamped to 0.25 to 4.
- `SetMusicPan`: Sets where music is heard, in `SetSoundPan`'s range, with 1 the right.
  - `music`: The music.
  - `pan`: 0 for left, 0.5 the middle, 1 for right.
- `GetMusicTimeLength`: Returns music's length (helix-services' `AudioStream.duration`).
  - `music`: The music.
  - returns: The length, in seconds, or 0 while it isn't known.

  Known once the music opens from a file. A server's file's length is known once its start and its last 64 KiB have arrived.
- `GetMusicTimePlayed`: Returns how far music has played, back to 0 at each loop, as raylib's does.
  - `music`: The music.
  - returns: The position, in seconds from its start.

  Remains unchanged while paused. Is 0 once stopped, or once played to its end without looping, and starts from 0 when played again.
- `LoadAudioStream`: Returns a stream that plays samples the application generates as it proceeds, each buffer as `UpdateAudioStream` provides it.
  - `sampleRate`: The frames a second, 8000 to 96000.
  - `sampleSize`: The bits in a sample: 8 (unsigned), 16 (signed) or 32 (float).
  - `channels`: The number of channels, 1 or 2.
  - returns: The stream, or one that isn't valid (`IsAudioStreamValid`) when it can't be created.

  `InitAudioDevice` must be called first.

  Played through helix-services' `SampleQueue`, which the platform resamples.
- `IsAudioStreamValid`: Returns whether a stream is open.
  - `stream`: The stream.
  - returns: True when it has its queue, a rate, a sample size and channels.
- `UnloadAudioStream`: Closes a stream, stopping it.
  - `stream`: The stream.
- `UpdateAudioStream`: Feeds a stream its next buffer of samples, as raylib's does, padding the rest of the buffer with silence.
  - `stream`: The stream.
  - `data`: The samples in the stream's sample size and channels, interleaved.
  - `frameCount`: How many frames.

  Accepted only once a buffer has been heard (`IsAudioStreamProcessed`), and only up to a buffer's frames (`SetAudioStreamBufferSizeDefault`). Otherwise the samples are discarded, and a warning is logged.
- `IsAudioStreamProcessed`: Returns whether a stream has room for another buffer, as raylib's double buffer has one free.
  - `stream`: The stream.
  - returns: True while it contains at most one buffer not yet heard, when `UpdateAudioStream` would accept samples.
- `PlayAudioStream`: Plays a stream: what it contains, and what it receives after.
  - `stream`: The stream.

  A stream with a callback (`SetAudioStreamCallback`) is filled by it at once.
- `PauseAudioStream`: Pauses a stream where it is.
  - `stream`: The stream.
- `ResumeAudioStream`: Resumes a paused stream.
  - `stream`: The stream.
- `IsAudioStreamPlaying`: Returns whether a stream is playing.
  - `stream`: The stream.
  - returns: True while it plays, even when it has exhausted its samples. False while it is paused, as raylib's is.
- `StopAudioStream`: Stops a stream, dropping the samples it hasn't played.
  - `stream`: The stream.
- `SetAudioStreamVolume`: Sets a stream's volume.
  - `stream`: The stream.
  - `volume`: 0 (silent) to 1.
- `SetAudioStreamPitch`: Sets a stream's pitch, absolute whatever was set before, as `SetSoundPitch` sets a sound's.
  - `stream`: The stream.
  - `pitch`: 1 for unchanged.

  Clamped to 0.25 to 4.
- `SetAudioStreamPan`: Sets where a stream is heard, in `SetSoundPan`'s range, with 1 the right.
  - `stream`: The stream.
  - `pan`: 0 for left, 0.5 the middle, 1 for right.
- `SetAudioStreamBufferSizeDefault`: Sets the frames in each of a stream's two buffers, for the streams opened after.
  - `size`: The frames.

  0 restores raylib's default, a 30th of a second at 44100 Hz (1470 frames).
- `SetAudioStreamCallback`: Sets the callback a stream queries for its samples, or removes it.
  - `stream`: The stream.
  - `callback`: Receives a buffer to populate, in the stream's sample size and channels, and its frames; null to remove it.

  While the stream plays, the callback is called with a buffer's frames to populate until the stream contains two buffers ahead of what is heard.

  Called on the main thread as each frame ends (`EndDrawing`'s poll), and once as the stream starts to play. raylib calls it on its audio thread.

  A frame long enough to empty both buffers is heard as a gap.

  Ignored for a stream that isn't open.
- `ExportWave`: Writes a wave to a sound file, and returns once it is written. See `ExportWaveAsCode` for writing a C header.
  - `wave`: The wave.
  - `fileName`: The file; its extension chooses the format.
  - returns: Whether it was written. Why it wasn't is logged.
- `ExportWaveAsCode`: Writes a wave as a C header, and returns once it is written. See `ExportWave` for writing a sound file.
  - `wave`: The wave.
  - `fileName`: The file; its name, upper case, names the defines and the array.
  - returns: Whether it was written. Why it wasn't is logged.
- `LoadWaveAsync`: Loads a sound file's samples, reporting when they are read: helix-raylib's own, in place of raylib's `LoadWave`. The formats are `LoadWaveFromMemoryAsync`'s, by the file's extension.
  - `fileName`: The file, as the application names it.
  - `loaded`: Receives the wave, its samples its own.
  - `failed`: Optional. Receives why it couldn't be loaded; when omitted, it is logged.

  The file's reader is chosen as the application builds when its name is a constant (a string, or constants joined with +), so an application naming only Ogg files doesn't include a WAV or QOA reader; a name known only while the application is running includes every reader, the one its extension names chosen then.

  An asynchronously loaded wave is invalid until `loaded` is called.
- `LoadWaveFromMemoryAsync`: Reads a sound file's samples from its bytes, reporting when they are read: helix-raylib's own, in place of raylib's `LoadWaveFromMemory`, as files other than WAV and QOA are decoded off the main thread. Each is read as raylib 5.5 reads it.
  - `fileType`: The file's extension with its dot: ".wav", ".qoa", ".ogg" or ".mp3", or the same in upper case.
  - `fileData`: The file's bytes.
  - `dataSize`: How many of them.
  - `loaded`: Receives the wave, its samples its own.
  - `failed`: Optional. Receives why it couldn't be read; when omitted, it is logged.

  A ".wav" file is read as dr_wav reads it, as 16-bit samples at the file's rate and channels (ADPCM and other compressed WAV encodings aren't read). A ".qoa" file is read as qoa.h reads it, as 16-bit samples, bit for bit. An ".ogg" file (Vorbis) is decoded by the platform at its own rate and converted to 16-bit as stb_vorbis converts its samples, its frames the stream's length, its last page's position. An ".mp3" file is decoded by the platform at its own rate, every frame of it, as raylib 5.5's dr_mp3 decodes it (a first Xing or Info frame is silence, and the encoder's delay and padding a LAME tag records are retained), and converted to 16-bit and then 32-bit float samples as that dr_mp3 converts them. An MP3's samples are raylib's and an Ogg file's within 1 in 32768 of them where the platform decodes as raylib does. Where its decoders differ, the samples differ in their last bits, and the frames a decoder omits from an Ogg stream's end (tens of them) are silence. A file of more than 2 channels is mixed to stereo. A ".flac" file isn't read ("WAVE: Data format not supported"). As raylib's, the extension is lower or upper case. The result arrives at a later frame.

  The reader is chosen as the application builds when `fileType` is a constant, so an application reading only Ogg files doesn't include a WAV or QOA reader; a type known only while the application is running includes every reader.

  An asynchronously loaded wave is invalid until `loaded` is called.


```haxe
static function LoadSoundAsync(fileName:String, loaded:Sound -> Void, ?failed:String -> Void):Void
static function LoadMusicStreamAsync(fileName:String, loaded:Music -> Void, ?failed:String -> Void):Void
static function ExportWaveAsync(wave:Wave, fileName:String, ?done:() -> Void, ?failed:String -> Void):Void
static function ExportWaveAsCodeAsync(wave:Wave, fileName:String, ?done:() -> Void, ?failed:String -> Void):Void
```

- `LoadSoundAsync`: Asynchronously loads and decodes a sound file, ready to play at once, replacing raylib's `LoadSound`. See `LoadMusicStreamAsync` for playing a file as it is read.
  - `fileName`: The file, as the application names it.
  - `loaded`: Receives the sound.
  - `failed`: Optional. Receives why it couldn't be loaded; when omitted, it is logged.

  `InitAudioDevice` must be called first.

  A file loaded again shares its first load's decoded sound.

  An asynchronously loaded sound is invalid until `loaded` is called.
- `LoadMusicStreamAsync`: Asynchronously opens a music file to be played as it is read, replacing raylib's `LoadMusicStream`. See `LoadSoundAsync` for decoding a file whole first.
  - `fileName`: The file, as the application names it, such as "assets/theme.ogg".
  - `loaded`: Receives the music, ready to play, once enough of the file has arrived to start.
  - `failed`: Optional. Receives why it couldn't be opened; when omitted, it is logged.

  `InitAudioDevice` must be called first.

  A FLAC file is refused.

  Never loaded whole: it is read as it plays (helix-services' `Audio.stream`).

  An asynchronously loaded music stream is invalid until `loaded` is called.
- `ExportWaveAsync`: Asynchronously writes a wave to a sound file, replacing raylib's `ExportWave`. See `ExportWaveAsCodeAsync` for writing a C header.
  - `wave`: The wave.
  - `fileName`: The file; its extension chooses the format.
  - `done`: Optional. Called once the file is written, or once it is refused, at a later poll.
  - `failed`: Optional. Receives why it wasn't, such as a wave without samples or another extension; when omitted, it is logged.

  The extension chooses the format:

  - ".wav": 8, 16 and 24-bit samples as integers, 32-bit as floats, as raylib's dr_wav writes them.
  - ".raw": the samples unchanged.

  A ".qoa" file is refused, though raylib writes one.

  The file is written and stored by `SaveFileDataAsync`.
- `ExportWaveAsCodeAsync`: Asynchronously writes a wave as a C header, replacing raylib's `ExportWaveAsCode`. See `ExportWaveAsync` for writing a sound file.
  - `wave`: The wave.
  - `fileName`: The file; its name, upper case, names the defines and the array.
  - `done`: Optional. Called once the file is written, or once it is refused, at a later poll.
  - `failed`: Optional. Receives why it wasn't; when omitted, it is logged.

  The header contains:

  - the frame count, sample rate, sample size and channel count, as defines.
  - the samples, as an array of floats with 4 places for 32-bit samples, else of bytes, 20 a line.

  The file is written by `SaveFileTextAsync`.
