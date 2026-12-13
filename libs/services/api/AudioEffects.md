# AudioEffects

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/audio/AudioEffects.hx`](../src/helix/services/audio/AudioEffects.hx), `import helix.services.audio.AudioEffects;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.AudioEffect;`](../../platform/api/AudioEffect.md), [`import helix.platform.IAudioEffects;`](../../platform/api/IAudioEffects.md).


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
