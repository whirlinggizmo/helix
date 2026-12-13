# AudioPlayer

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AudioPlayer.hx`](../src/helix/gyre/AudioPlayer.hx), `import helix.gyre.AudioPlayer;`
Types of other libraries it names: [`import helix.services.audio.AudioData;`](../../../libs/services/api/AudioData.md), [`import helix.services.audio.AudioGroup;`](../../../libs/services/api/AudioGroup.md), [`import helix.services.audio.AudioStream;`](../../../libs/services/api/AudioStream.md).


Represents a sound the application plays: a sound's data or a stream, with its group, volume, pitch, pan and loop.

A player is an object, the application's own, and its sound is a resource, assigned by its handle. A sound whose handle isn't ready when it's played is started once it is ready. Each `play` of a sound's data starts another voice while the ones before it play on, so a shot fired often overlaps itself. A stream has a single voice, and `play` starts it again.

Every sound is played by a player, and a player belongs to the scene whose code creates it: in its `preload`, `enter`, `fixedUpdate`, `update` or `exit`, or in a timer's or a tween's callback. The player is disposed with that scene unless `dispose` is called sooner, as the scene's nodes are. A player doesn't continue into the next scene: each scene plays its own music. The first player, or the first group (`Application.createAudioGroup`), installs the application's audio.

While the scene is paused, the voices of a player whose `processMode` is `Pausable` are stopped where they are and continue once the pause ends, the player's `state` still `Playing`. A `play` while the scene is paused starts once the pause ends. While the window is hidden, every player's voices are stopped in the same way, whatever its `processMode`.

```haxe
import helix.gyre.AudioPlayer;

var shot = new AudioPlayer(resources.loadAudioData("assets/sounds/shot.wav"));
shot.group = effects;
shot.play();

var music = AudioPlayer.fromStream(resources.loadAudioStream("assets/sounds/music.ogg"));
music.processMode = Always;
music.loop = true;
music.volume = 0.5;
music.play();
```

```haxe
function new(?audioDataHandle:ResourceHandle<AudioData>)
static function fromStream(audioStreamHandle:ResourceHandle<AudioStream>):AudioPlayer
var audioDataHandle(default, set):ResourceHandle<AudioData>
var audioStreamHandle(default, set):ResourceHandle<AudioStream>
var group:AudioGroup
var volume(default, set):Float
var pitch(default, set):Float
var pan(default, set):Float
var loop:Bool
var processMode:ProcessMode
var state(default, null):PlayState
function play():Void
function pause():Void
function resume():Void
function stop():Void
function dispose():Void
```

- `new`: Creates a player, `Stopped`, that belongs to the scene whose code runs.
  - `audioDataHandle`: Optional. The handle of the sound's data, from `Resources.loadAudioData` or `Resources.createAudioData`. A player without a sound isn't heard.
  - throws `String`: When a scene's code isn't running.
- `fromStream`: Creates a player of a stream, which is read from its asset as it plays, as music is. The player belongs to the scene whose code runs.
  - `audioStreamHandle`: The stream's handle, from `Resources.loadAudioStream`.
  - returns: The player.
  - throws `String`: When a scene's code isn't running.
- `audioDataHandle`: Gets or sets the handle of the sound's data, `ResourceHandle.none` when the player is created without one. A change applies to the voices started after it.
- `audioStreamHandle`: Gets or sets the handle of the stream played in place of a sound's data, `ResourceHandle.none` for a player of a sound's data. Setting it stops the stream's voice.
- `group`: Gets or sets the group the player's voices are played in, or null for `Application.masterAudio`. Null by default. A change applies to the voices started after it.
- `volume`: Gets or sets the volume of the player's voices, from 0 to 1, clamped. 1 by default. A change is heard at once on the voices playing.
- `pitch`: Gets or sets the pitch of the player's voices, as a factor of the sound's own, from 0.25 to 4, clamped. 1 by default. A change is heard at once on the voices playing.
- `pan`: Gets or sets where the player's voices are heard, from -1 at the left to 1 at the right, clamped. 0 by default. A change is heard at once on the voices playing.
- `loop`: Gets or sets a value indicating whether a voice starts again at its end. False by default. A change applies to the voices started after it.
- `processMode`: Gets or sets the player's process mode: whether its voices stop while the scene is paused. `Pausable` by default. `Always` is set on a player heard while the scene is paused, such as the music. `Inherit` is the scene's own mode, `Pausable`.
- `state`: Gets the player's state. It is `Playing` while one of its voices plays or waits to start, also while the scene's pause stops the voices, and `Complete` once the last has ended. It is `Paused` after `pause` alone.
- `play`: Plays the sound from its start. Another voice is started for a sound's data, and a stream's voice is started again. The voices of a paused player are stopped first. A sound whose handle isn't ready, or a player whose voices the scene's pause stops, starts once the sound is ready and the pause has ended.
- `pause`: Pauses the player's voices where they are. The state is `Paused` until `resume`, `play` or `stop`, and the scene's pause doesn't change it.
- `resume`: Continues the paused voices.
- `stop`: Stops the player's voices.
- `dispose`: Stops the player's voices and releases its use of its sound. The player isn't used after it: a call on a disposed player is refused and logged. A player is disposed with its scene, so this is called only for a player released while the scene plays.
