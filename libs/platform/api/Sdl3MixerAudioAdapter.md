# Sdl3MixerAudioAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/audio/sdl3mixer/Sdl3MixerAudioAdapter.hx`](../src/helix/platform/adapters/audio/sdl3mixer/Sdl3MixerAudioAdapter.hx), `import helix.platform.adapters.audio.sdl3mixer.Sdl3MixerAudioAdapter;`, implements `IAudio`

Provides `IAudio` natively over SDL3_mixer on SDL3's default playback device.

Voices are SDL3_mixer's tracks; a stream is decoded on the main thread at each poll, up to a second ahead, from a file or from a download as it arrives, in its file's channels. A queue is an SDL audio stream its track plays, SDL resampling it. A stream's position is counted from what was decoded and what its track hasn't consumed yet, and it is moved by SDL3_mixer's own decoder seek. A download opens once 16 KiB have arrived (or the whole, when smaller), tried again each time what has arrived doubles while its codec can't open it yet; it is decoded only while 16 KiB ahead of the decoder's reads, or complete, and its voice sounds once a second is decoded. A download that fails plays to where it stopped, then ends. A `Remote` source fails: the caller downloads it, `playsUrls` being false.

```haxe
function new()
var available(get, never):Bool
var running(get, never):Bool
var playsUrls(get, never):Bool
function createClip(samples:haxe.io.Bytes, channelCount:Int):Int
function disposeClip(clip:Int):Void
function openStream(source:StreamSource, opened:Int -> Void, failed:String -> Void):() -> Void
function disposeStream(stream:Int):Void
function getStreamDuration(stream:Int):Float
function getStreamChannelCount(stream:Int):Int
function createQueue(channelCount:Int, sampleRate:Int):Int
function queueSamples(queue:Int, samples:haxe.io.Bytes):Void
function getQueuedFrameCount(queue:Int):Int
function disposeQueue(queue:Int):Void
function playQueue(queue:Int, volume:Float):Int
function playClip(clip:Int, loop:Bool, volume:Float):Int
function playStream(stream:Int, loop:Bool, volume:Float):Int
function stop(voice:Int):Void
function pause(voice:Int, paused:Bool):Void
function setVolume(voice:Int, volume:Float):Bool
function setPitch(voice:Int, pitch:Float):Bool
function setPan(voice:Int, pan:Float):Bool
function isPlaying(voice:Int):Bool
function getPosition(voice:Int):Float
function setPosition(voice:Int, seconds:Float):Bool
function poll():Void
function dispose():Void
```

- `new`: Creates the output, opening the default playback device; without one, clips are still created, audio doesn't play and `available` is false.
