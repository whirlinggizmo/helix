# SampleQueue

[Back to the library](README.md)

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
