# Analyser

[Back to the library](README.md)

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
