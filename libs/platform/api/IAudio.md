# IAudio

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IAudio.hx`](../src/helix/platform/IAudio.hx), `import helix.platform.IAudio;`, extends `IPollable`

Defines the sound output, which plays clips stored whole, streams played as they are read, and queues of samples fed as they play.

Each playing of a clip, a stream or a queue is a voice. Clip, stream, queue and voice ids are the adapter's. Samples are 32-bit float PCM, -1 to 1, mono or stereo; stereo samples are interleaved, left first. A clip's rate is 44100 Hz. A stream plays its file's channels.

A browser starts its audio on the page's first key or pointer press, and suspends it while the page is hidden or blurred. Natively, audio runs once the device opens.

```haxe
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
function playClip(clip:Int, loop:Bool, volume:Float):Int
function playStream(stream:Int, loop:Bool, volume:Float):Int
function playQueue(queue:Int, volume:Float):Int
function stop(voice:Int):Void
function pause(voice:Int, paused:Bool):Void
function setVolume(voice:Int, volume:Float):Bool
function setPitch(voice:Int, pitch:Float):Bool
function setPan(voice:Int, pan:Float):Bool
function getPosition(voice:Int):Float
function setPosition(voice:Int, seconds:Float):Bool
function isPlaying(voice:Int):Bool
function poll():Void
function dispose():Void
```

- `available`: Gets a value indicating whether there is an output at all. It is false natively when the system doesn't have an audio device.
- `running`: Gets a value indicating whether voices are heard now.
  In a browser it is false until the page's first key press, mouse button or tap. The adapter listens for that press and unlocks audio itself. It is false again while the page is hidden. Natively it is true once the device opens. A voice requested before audio runs waits, and starts once audio runs (`playClip`).
- `playsUrls`: Gets a value indicating whether `openStream` plays a `Remote` source's URL itself.
  It is true in a browser, whose media element streams the URL. It is false natively, where the caller downloads the file and opens the download as a `Downloading` source.
- `createClip`: Copies samples into a new clip.
  - `samples`: 32-bit float PCM at 44100 Hz, -1 to 1, interleaved when stereo.
  - `channelCount`: The channels, 1 (mono) or 2 (stereo).
  - returns: The clip's id.
  - throws `String`: When channels isn't 1 or 2, the samples don't contain a whole frame, or room for the clip isn't available.

  A partial frame at the end is ignored.
- `disposeClip`: Disposes a clip and stops its voices.
  - `clip`: The clip.
  - throws `String`: For an unknown clip.
- `openStream`: Opens a source to play as it is read.
  - `source`: What to play.
  - `opened`: Receives the stream's id.
  - `failed`: Receives why the source can't be opened. Natively, the cause is a `Remote` source, a file its codec can't read, or a download that failed or ended unreadable. In a browser, it is a load error, metadata not arriving within 15 seconds, or a `Downloading` source.
  - returns: A function that aborts the open. The callbacks aren't called after it, and an opened stream is closed.

  One of `opened` or `failed` is called once, on the main thread, never during this call. A download is opened once enough of it has arrived for its codec. A `Local` source's file must outlive the stream.
- `disposeStream`: Disposes a stream and stops its voices.
  - `stream`: The stream.
  - throws `String`: For an unknown stream.
- `getStreamDuration`: Returns a stream's length.
  - `stream`: The stream.
  - returns: The length in seconds, or 0 while it is unknown.
  - throws `String`: For an unknown stream.

  The length may be unknown at first and known later. Natively, a `Downloading` source's length is unknown until all of it has arrived. In a page, it is unknown for a live stream.
- `getStreamChannelCount`: Returns how many channels a stream plays.
  - `stream`: The stream.
  - returns: 1 (mono) or 2 (stereo); a file of more plays as stereo. 0 when it can't determine them: in a page, where a stream's channels are read from its file's first bytes (helix-formats' `AudioHeader`), a kind it doesn't read or a fetch that failed.
  - throws `String`: For an unknown stream.
- `createQueue`: Creates a queue, which plays the samples added to it as it proceeds.
  - `channelCount`: The channels, 1 (mono) or 2 (stereo).
  - `sampleRate`: The samples' rate in frames a second, 8000 to 96000.
  - returns: The queue's id.
  - throws `String`: When channels or sampleRate is out of range.

  Samples are added with `queueSamples` and played by `playQueue`, back to back without a gap while they are added ahead of what is heard. The platform resamples them to the output's rate.
- `queueSamples`: Adds samples to the end of a queue.
  - `queue`: The queue.
  - `samples`: 32-bit float PCM at the queue's rate, -1 to 1, interleaved when stereo.
  - throws `String`: For an unknown queue.

  They are copied. Samples added while the queue doesn't have a voice wait for `playQueue`. A partial frame at the end is ignored.
- `getQueuedFrameCount`: Returns how many frames a queue contains that haven't been heard yet.
  - `queue`: The queue.
  - returns: The frames queued and not yet played.
  - throws `String`: For an unknown queue.
- `disposeQueue`: Disposes a queue and stops its voice.
  - `queue`: The queue.
  - throws `String`: For an unknown queue.
- `playClip`: Starts a clip playing.
  - `clip`: The clip.
  - `loop`: True to play it again from the start each time it ends.
  - `volume`: The volume, 0 to 1.
  - returns: The voice's id, or 0 when an output doesn't exist (`available`).
  - throws `String`: For an unknown clip.

  A voice requested before audio runs waits, and retains any volume, pitch, pan and pause set on it. It starts at the first `poll` after audio runs. Meanwhile `isPlaying` is true for it.
- `playStream`: Starts a stream playing from its beginning.
  - `stream`: The stream.
  - `loop`: True to play it again from the start each time it ends.
  - `volume`: The volume, 0 to 1.
  - returns: The voice's id, or 0 when an output doesn't exist (`available`) or, natively, when the file can't be played.
  - throws `String`: For an unknown stream.

  A voice requested before audio runs waits and starts once audio runs, as `playClip`'s does.
- `playQueue`: Starts a queue playing what it contains and what is added to it.
  - `queue`: The queue.
  - `volume`: The volume, 0 to 1.
  - returns: The voice's id, or 0 when an output doesn't exist (`available`).
  - throws `String`: For an unknown queue.

  A queue has one voice at a time: playing it again stops its earlier voice and retains its samples. A queue that exhausts its samples continues playing, silent, and resumes as soon as more are added; its voice ends only when stopped. A voice requested before audio runs waits and starts once audio runs, as `playClip`'s does.
- `stop`: Stops a voice.
  - `voice`: The voice.

  Stopping a queue's voice discards the samples it hadn't played yet. It doesn't do anything for an unknown or ended voice.
- `pause`: Pauses or resumes a voice.
  - `voice`: The voice.
  - `paused`: True to pause it, false to resume it.

  It doesn't do anything for an unknown voice.
- `setVolume`: Sets a voice's volume.
  - `voice`: The voice.
  - `volume`: The volume, 0 to 1.
  - returns: False, without changing anything, when the voice isn't playing (unknown, stopped or ended) or the volume is outside 0 to 1.

  The change is ramped over a few milliseconds (the output's next block), so a fade stepped once a frame doesn't click.
- `setPitch`: Sets a voice's playback rate, which changes its pitch and length together.
  - `voice`: The voice.
  - `pitch`: The rate, 0.25 to 4, where 1 plays as recorded.
  - returns: False, without changing anything, when the voice isn't playing (unknown, stopped or ended).

  On a queue's voice in a page, the block playing (what one `queueSamples` call added) finishes at the rate it had, and the blocks after it play at the new rate. Natively the change is immediate.
- `setPan`: Sets a voice's pan.
  - `voice`: The voice.
  - `pan`: The pan, -1 (left) to 1 (right), where 0 is the middle.
  - returns: False, without changing anything, when the voice isn't playing (unknown, stopped or ended).

  A mono voice is panned by equal power: at 0 each side hears it at about 0.71. A stereo voice is balanced: at 0 each side hears its own channel unchanged, and toward one side the far channel fades by equal power and is mixed into the near one, as Web Audio's `StereoPannerNode` does. The change is ramped as a volume change is.
- `getPosition`: Returns how far a voice has played.
  - `voice`: The voice.
  - returns: The position in seconds from the start of its clip, stream or queue; 0 for an unknown or ended voice.

  A looping voice returns to 0 at each loop. A queue's voice counts the frames it has played since `playQueue`. Natively a stream's voice counts what the output has read from it, a few milliseconds ahead of what is heard.
- `setPosition`: Moves a playing or paused voice to a position.
  - `voice`: The voice.
  - `seconds`: The position in seconds from the start, 0 or more.
  - returns: False, without changing anything, when the voice isn't playing (unknown, stopped or ended), is a queue's, or can't be moved there.

  A position past the end is clamped to the end, where a voice that doesn't loop ends. A queue's voice can't be moved. In a page, a stream moves only within what its media element can seek (`HTMLMediaElement.seekable`), which a server that doesn't accept range requests prevents.
- `isPlaying`: Returns whether a voice is still playing or paused.
  - `voice`: The voice.
  - returns: False once the voice has ended or been stopped, and for an unknown voice.
- `poll`: Feeds streamed voices, opens downloads that have arrived far enough, and delivers what the platform's threads finished.
  The application calls it once a frame.
- `dispose`: Stops every voice, disposes every stream, queue and clip, and closes the output.
