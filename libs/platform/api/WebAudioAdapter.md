# WebAudioAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/audio/webaudio/WebAudioAdapter.hx`](../src/helix/platform/adapters/audio/webaudio/WebAudioAdapter.hx), `import helix.platform.adapters.audio.webaudio.WebAudioAdapter;`, implements `IAudio`

Provides `IAudio` in a browser page, over Web Audio.

Clips are AudioBuffers and streams media elements routed through the audio graph, each voice a source through a gain and a stereo panner, its volume and pan changes approached by setTargetAtTime and its pitch the source's playback rate. A queue's blocks are AudioBuffers scheduled back to back on the context's clock, the browser resampling them; a pitch change reschedules the blocks not yet started. The page's first key, click or tap unlocks audio, as browsers allow it to start only in a user gesture; the page losing focus or being hidden suspends it. A voice requested before then waits, its volume, pitch, pan and pause retained: a clip's or a queue's starts at the first poll once audio runs, and a stream's in the gesture itself, as a phone starts a media element only in one. A stream's voice the browser refuses to play there or later waits again, for the next gesture. A stream retains its media elements, each played once, muted, in the first gesture after it opens, so a phone plays it later without one.

```haxe
function new()
var available(get, never):Bool
var playsUrls(get, never):Bool
var running(get, never):Bool
function createClip(samples:haxe.io.Bytes, channelCount:Int):Int
function getStreamDuration(stream:Int):Float
function getStreamChannelCount(stream:Int):Int
function openStream(source:StreamSource, opened:Int -> Void, failed:String -> Void):() -> Void
function playClip(clip:Int, loop:Bool, volume:Float):Int
function playStream(stream:Int, loop:Bool, volume:Float):Int
function createQueue(channelCount:Int, sampleRate:Int):Int
function queueSamples(queue:Int, samples:haxe.io.Bytes):Void
function getQueuedFrameCount(queue:Int):Int
function disposeQueue(queue:Int):Void
function playQueue(queue:Int, volume:Float):Int
function stop(id:Int):Void
function pause(id:Int, paused:Bool):Void
function setVolume(id:Int, volume:Float):Bool
function setPitch(id:Int, pitch:Float):Bool
function setPan(id:Int, pan:Float):Bool
function isPlaying(id:Int):Bool
function getPosition(id:Int):Float
function setPosition(id:Int, seconds:Float):Bool
function disposeClip(id:Int):Void
function disposeStream(id:Int):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the output, listening for the page's gestures (as they reach the window, before the page's own handlers) and its visibility; an AudioContext doesn't exist until a gesture unlocks audio.
- `poll`: Starts the voices that waited, in the order requested, once audio runs (but for a stream's the browser refused, which wait for a gesture), and releases queue blocks played; media elements and the audio graph run on their own.
