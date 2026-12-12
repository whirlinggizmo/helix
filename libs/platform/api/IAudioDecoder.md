# IAudioDecoder

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IAudioDecoder.hx`](../src/helix/platform/IAudioDecoder.hx), `import helix.platform.IAudioDecoder;`, extends `IPollable`

Defines audio decoding from a whole file into 32-bit float PCM at the rate requested.

It reads WAV (PCM or float, at any rate), Ogg Vorbis, MP3 and FLAC files, resampled to the rate requested unless it is the file's own. A clip plays at 44100 Hz (`IAudio.createClip`), so an application decoding for one requests 44100; one retaining a file's samples as they are requests the rate its header records (helix-formats' `AudioHeader.readSampleRate`). A mono file decodes to mono and a stereo file to stereo, interleaved, left first. A file of more channels is mixed down to stereo by the platform's speaker mix: SDL's channel conversion natively, Web Audio's down-mix in a page, which may differ slightly. Samples are -1 to 1.

```haxe
function decode(encoded:haxe.io.Bytes, sampleRate:Int, decoded:(samples:haxe.io.Bytes, channelCount:Int) -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `decode`: Decodes a file, off the main thread where the platform can.
  - `encoded`: The file's bytes.
  - `sampleRate`: The frames a second to decode at.
  - `decoded`: Receives the samples, at `sampleRate`, and their number of channels, 1 or 2.
  - `failed`: Receives why the file can't be read.

  One of `decoded` or `failed` is called once, on the main thread, never during this call.
- `poll`: Delivers what finished on the platform's threads since the last poll. The application calls it once a frame.
- `dispose`: Closes the decoder. A decode still in progress finishes without calling back.
