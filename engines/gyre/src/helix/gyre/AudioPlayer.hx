package helix.gyre;

import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.audio.AudioGroup;

/** Represents a sound the application plays: a sound's data or a stream, with its group, volume, pitch, pan and loop.

	A player is an object, the application's own, and its sound is a resource, assigned by its handle. A sound whose handle isn't
	ready when it's played is started once it is ready. Each `play` of a sound's data starts another voice while the ones before it
	play on, so a shot fired often overlaps itself. A stream has a single voice, and `play` starts it again. The player's voices are
	stopped where they are while the application is suspended, when their group is under `Application.suspendedAudio`.

	A player isn't disposed with a scene, so music continues from one scene to the next. A scene's own players are disposed in its
	`exit`.

	```haxe
	import helix.gyre.AudioPlayer;

	var shot = new AudioPlayer(resources.loadAudioData("assets/sounds/shot.wav"));
	shot.group = effects;
	shot.play();

	var music = AudioPlayer.fromStream(resources.loadAudioStream("assets/sounds/music.ogg"));
	music.loop = true;
	music.volume = 0.5;
	music.play();
	``` */
extern class AudioPlayer {
	/** Creates a player of a stream, which is read from its asset as it plays, as music is.

		@param audioStreamHandle  The stream's handle, from `Resources.loadAudioStream`.
		@return  The player. */
	static function fromStream(audioStreamHandle:ResourceHandle<AudioStream>):AudioPlayer;

	/** Creates a player, `Stopped`.

		@param audioDataHandle  Optional. The handle of the sound's data, from `Resources.loadAudioData` or
			`Resources.createAudioData`. A player without a sound isn't heard. */
	function new(?audioDataHandle:ResourceHandle<AudioData>);

	/** Gets or sets the handle of the sound's data, or null. A change applies to the voices started after it. */
	var audioDataHandle:ResourceHandle<AudioData>;

	/** Gets or sets the handle of the stream played in place of a sound's data, or null. Setting it stops the stream's voice. */
	var audioStreamHandle:ResourceHandle<AudioStream>;

	/** Gets or sets the group the player's voices are played in, or null for `audio.master`. Null by default. A change applies to
		the voices started after it. */
	var group:AudioGroup;

	/** Gets or sets the volume of the player's voices, from 0 to 1, clamped. 1 by default. A change is heard at once on the voices
		playing. */
	var volume:Float;

	/** Gets or sets the pitch of the player's voices, as a factor of the sound's own. 1 by default. A change is heard at once on
		the voices playing. */
	var pitch:Float;

	/** Gets or sets where the player's voices are heard, from -1 at the left to 1 at the right, clamped. 0 by default. A
		change is heard at once on the voices playing. */
	var pan:Float;

	/** Gets or sets a value indicating whether a voice starts again at its end. False by default. */
	var loop:Bool;

	/** Gets the player's state. It is `Playing` while one of its voices plays, and `Complete` once the last has ended. */
	var state(default, null):PlayState;

	/** Plays the sound from its start. Another voice is started for a sound's data, and a stream's voice is started again. */
	function play():Void;

	/** Pauses the player's voices where they are. */
	function pause():Void;

	/** Continues the paused voices. */
	function resume():Void;

	/** Stops the player's voices. */
	function stop():Void;

	/** Stops the player's voices and releases its use of its sound. The player isn't used after it. */
	function dispose():Void;
}
