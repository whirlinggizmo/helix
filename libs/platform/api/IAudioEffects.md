# IAudioEffects

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IAudioEffects.hx`](../src/helix/platform/IAudioEffects.hx), `import helix.platform.IAudioEffects;`, extends `IPollable`

Defines effects on what voices play, and reading what they play, over an `IAudio` output.

Voices play into chains, and each chain plays into another chain or into the mix, which is a chain too (`mix`), so chains form a tree as an engine's buses do. Each chain applies its effects and analysers in the order they were added (`AudioEffect`), then plays into the chain above it. A voice plays into the mix until it is sent to another chain (`send`). An application that never constructs an `IAudioEffects` doesn't include any of its code: every voice plays straight to the output.

Chain and effect ids are the adapter's. The effects execute where the platform mixes, on its audio thread natively and in the page's audio graph in a browser, so this interface never executes an application's code on the audio thread.

```haxe
var mix(get, never):Int
function createChain(?output:Int):Int
function disposeChain(chain:Int):Void
function send(voice:Int, chain:Int):Bool
function addEffect(chain:Int, effect:AudioEffect):Int
function addAnalyser(chain:Int, frameCount:Int):Int
function setEffect(effect:Int, settings:AudioEffect):Bool
function setBypassed(effect:Int, bypassed:Bool):Bool
function removeEffect(effect:Int):Void
function getSamples(effect:Int, into:haxe.io.Bytes):Int
function getFramesPassed(effect:Int):Float
function getSpectrum(effect:Int, into:haxe.io.Bytes):Int
function poll():Void
function dispose():Void
```

- `mix`: Gets the chain everything plays through last, on its way to the output. It can't be disposed.
- `createChain`: Creates a chain.
  - `output`: Optional. The chain it plays into. Defaults to `mix`.
  - returns: The chain's id.
  - throws `String`: For an unknown output chain.
- `disposeChain`: Disposes a chain and its effects. Its voices, and the chains that played into it, play into its output chain from then on.
  - `chain`: The chain.

  It doesn't do anything for the mix or an unknown chain.
- `send`: Sends a voice into a chain, from what it plays next.
  - `voice`: The voice, as `IAudio` returned it.
  - `chain`: The chain, or `mix` to play straight into the mix.
  - returns: False, without changing anything, when the voice isn't playing (unknown, stopped or ended) or the chain is unknown.
- `addEffect`: Adds an effect at the end of a chain.
  - `chain`: The chain.
  - `effect`: The effect and its settings.
  - returns: The effect's id.
  - throws `String`: For an unknown chain, or a setting outside its range.
- `addAnalyser`: Adds an analyser at the end of a chain. It doesn't change anything, and retains the latest frames that pass it, for `getSamples` and `getSpectrum`. It is removed and bypassed as an effect is.
  - `chain`: The chain.
  - `frameCount`: How many frames it retains, a power of two from 32 to 32768.
  - returns: The analyser's id, which is an effect's id.
  - throws `String`: For an unknown chain, or a frame count that isn't a power of two from 32 to 32768.
- `setEffect`: Changes an effect's settings.
  - `effect`: The effect.
  - `settings`: Its new settings, of the same kind as when it was added.
  - returns: False, without changing anything, for an unknown effect, an analyser, one of another kind, or a setting outside its range.

  The change is ramped over the output's next block, as `IAudio.setVolume` is, so a filter swept once a frame doesn't click.
- `setBypassed`: Disables an effect or enables it again, preserving its place and settings. Disabled, it passes what plays unchanged.
  - `effect`: The effect.
  - `bypassed`: True to disable it, false to enable it.
  - returns: False for an unknown effect.
- `removeEffect`: Removes an effect from its chain.
  - `effect`: The effect.

  It doesn't do anything for an unknown effect.
- `getSamples`: Copies the latest frames an analyser retained, as they were heard.
  - `effect`: The analyser.
  - `into`: Receives the frames as 32-bit floats, stereo interleaved, left first, the oldest first. Its length sets how many, up to the analyser's frame count.
  - returns: The frames copied: 0 for an unknown analyser, and fewer than requested until enough have played.

  Natively the frames are copied out on the audio thread and read here, up to one output block late.
- `getFramesPassed`: Returns how many frames have passed an analyser since it was added, so a reader can determine which of the latest frames are new.
  - `effect`: The analyser.
  - returns: The frames, counted as `getSamples` receives them; 0 for an unknown analyser.
- `getSpectrum`: Measures the latest frames an analyser retained by frequency, as Web Audio's `AnalyserNode.getFloatFrequencyData` does.
  - `effect`: The analyser.
  - `into`: Receives the bands as 32-bit floats in decibels, from 0 Hz up to half the output's rate. Its length sets how many, up to half the analyser's frame count.
  - returns: The bands written: 0 for an unknown analyser.

  The channels are mixed to one, windowed (Blackman) and transformed. Each band is smoothed against the last measure, 0.8 of the old to 0.2 of the new.
- `poll`: Delivers what the audio thread retained since the last poll. The application calls it once a frame.
- `dispose`: Removes every effect and chain, and sends every voice straight to the output again.
