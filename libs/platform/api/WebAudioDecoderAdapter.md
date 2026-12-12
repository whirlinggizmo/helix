# WebAudioDecoderAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/audiodecoder/webaudio/WebAudioDecoderAdapter.hx`](../src/helix/platform/adapters/audiodecoder/webaudio/WebAudioDecoderAdapter.hx), `import helix.platform.adapters.audiodecoder.webaudio.WebAudioDecoderAdapter;`, implements `IAudioDecoder`

Provides `IAudioDecoder` in a browser page: decodeAudioData on an OfflineAudioContext created at the rate requested, which doesn't require a user gesture and resamples to its rate, in the file's channels; a file of more than 2 is rendered through a stereo OfflineAudioContext, which mixes it down by Web Audio's speaker rules. A rate a context can't accept fails the decode.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, sampleRate:Int, decoded:(samples:haxe.io.Bytes, channelCount:Int) -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder; the page's decoding contexts are created at the first decode at each rate.
