package helix.gyre;

import helix.log.Log;
import helix.services.audio.Audio;
import helix.services.audio.AudioData;
import helix.services.audio.AudioGroup;
import helix.services.audio.AudioStream;
import helix.services.audio.Voice;

/** Represents a sound the application plays: a sound's data or a stream, with its group, volume, pitch, pan and loop.

	A player is an object, the application's own, and its sound is a resource, assigned by its handle. A sound whose handle isn't
	ready when it's played is started once it is ready. Each `play` of a sound's data starts another voice while the ones before it
	play on, so a shot fired often overlaps itself. A stream has a single voice, and `play` starts it again.

	Every sound is played by a player, and a player belongs to the scene whose code creates it: in its `preload`, `enter`,
	`fixedUpdate`, `update` or `exit`, or in a timer's or a tween's callback. The player is disposed with that scene unless `dispose` is
	called sooner, as the scene's nodes are. A player doesn't continue into the next scene: each scene plays its own music. The first
	player, or the first group (`Application.createAudioGroup`), installs the application's audio.

	While the scene is paused, the voices of a player whose `processMode` is `Pausable` are stopped where they are and continue once
	the pause ends, the player's `state` still `Playing`. A `play` while the scene is paused starts once the pause ends. While the
	window is hidden, every player's voices are stopped in the same way, whatever its `processMode`.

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
	``` */
class AudioPlayer {
	/** Creates a player of a stream, which is read from its asset as it plays, as music is. The player belongs to the scene whose code
		runs.

		@param audioStreamHandle  The stream's handle, from `Resources.loadAudioStream`.
		@return  The player.
		@throws String  When a scene's code isn't running. */
	public static function fromStream(audioStreamHandle:ResourceHandle<AudioStream>):AudioPlayer {
		var player = new AudioPlayer();
		player.audioStreamHandle = audioStreamHandle;
		return player;
	}

	/** Creates a player, `Stopped`, that belongs to the scene whose code runs.

		@param audioDataHandle  Optional. The handle of the sound's data, from `Resources.loadAudioData` or
			`Resources.createAudioData`. A player without a sound isn't heard.
		@throws String  When a scene's code isn't running. */
	public function new(?audioDataHandle:ResourceHandle<AudioData>) {
		var running = Scene.running;
		if (running == null || running.owner == null)
			throw 'an AudioPlayer is created by a scene\'s code (preload, enter, fixedUpdate, update, exit, or a timer\'s or tween\'s callback), and belongs to that scene';
		if (Application.updatePlayers == null) {
			Application.updatePlayers = scene -> for (player in scene.players)
				player.update();
			Application.disposePlayers = scene -> while (scene.players.length > 0)
				scene.players[scene.players.length - 1].dispose();
		}
		scene = running;
		audio = running.owner.useAudio();
		resources = running.owner.resources;
		scene.players.push(this);
		if (audioDataHandle != null)
			this.audioDataHandle = audioDataHandle;
	}

	/** Gets or sets the handle of the sound's data, `ResourceHandle.none` when the player is created without one. A change applies to the
		voices started after it. */
	public var audioDataHandle(default, set):ResourceHandle<AudioData> = ResourceHandle.none;

	/** Gets or sets the handle of the stream played in place of a sound's data, `ResourceHandle.none` for a player of a sound's data. Setting it
		stops the stream's voice. */
	public var audioStreamHandle(default, set):ResourceHandle<AudioStream> = ResourceHandle.none;

	/** Gets or sets the group the player's voices are played in, or null for `Application.masterAudio`. Null by default. A change applies to
		the voices started after it. */
	public var group:AudioGroup = null;

	/** Gets or sets the volume of the player's voices, from 0 to 1, clamped. 1 by default. A change is heard at once on the voices
		playing. */
	public var volume(default, set):Float = 1;

	/** Gets or sets the pitch of the player's voices, as a factor of the sound's own, from 0.25 to 4, clamped. 1 by default. A change
		is heard at once on the voices playing. */
	public var pitch(default, set):Float = 1;

	/** Gets or sets where the player's voices are heard, from -1 at the left to 1 at the right, clamped. 0 by default. A
		change is heard at once on the voices playing. */
	public var pan(default, set):Float = 0;

	/** Gets or sets a value indicating whether a voice starts again at its end. False by default. A change applies to the voices
		started after it. */
	public var loop:Bool = false;

	/** Gets or sets the player's process mode: whether its voices stop while the scene is paused. `Pausable` by default. `Always` is
		set on a player heard while the scene is paused, such as the music. `Inherit` is the scene's own mode, `Pausable`. */
	public var processMode:ProcessMode = Pausable;

	/** Gets the player's state. It is `Playing` while one of its voices plays or waits to start, also while the scene's pause stops
		the voices, and `Complete` once the last has ended. It is `Paused` after `pause` alone. */
	public var state(default, null):PlayState = Stopped;

	/** Plays the sound from its start. Another voice is started for a sound's data, and a stream's voice is started again. The voices
		of a paused player are stopped first. A sound whose handle isn't ready, or a player whose voices the scene's pause stops, starts
		once the sound is ready and the pause has ended. */
	public function play():Void {
		if (refused("play"))
			return;
		if (state == Paused)
			stopVoices();
		if (audioStreamHandle.toInt() != 0) {
			stopVoices();
			waiting = 1;
		} else if (audioDataHandle.toInt() != 0)
			waiting++;
		else
			return;
		state = Playing;
		startWaiting();
	}

	/** Pauses the player's voices where they are. The state is `Paused` until `resume`, `play` or `stop`, and the scene's pause doesn't
		change it. */
	public function pause():Void {
		if (refused("pause") || state != Playing)
			return;
		state = Paused;
		apply();
	}

	/** Continues the paused voices. */
	public function resume():Void {
		if (refused("resume") || state != Paused)
			return;
		state = Playing;
		apply();
		startWaiting();
	}

	/** Stops the player's voices. */
	public function stop():Void {
		if (refused("stop"))
			return;
		stopVoices();
		state = Stopped;
	}

	/** Stops the player's voices and releases its use of its sound. The player isn't used after it: a call on a disposed player is
		refused and logged. A player is disposed with its scene, so this is called only for a player released while the scene plays. */
	public function dispose():Void {
		if (refused("dispose"))
			return;
		stopVoices();
		state = Stopped;
		resources.endUse(audioDataHandle);
		resources.endUse(audioStreamHandle);
		scene.players.remove(this);
		disposed = true;
	}

	// The scene the player belongs to.
	final scene:Scene;
	final audio:Audio;
	final resources:Resources;
	// The voices started that haven't ended.
	final voices:Array<Voice> = [];
	// The plays waiting for the sound to be ready or for the pause to end, each a voice to start: one at most for a stream.
	var waiting = 0;
	var disposed = false;

	// Matched to the scene's pause and the window at a frame's start: the ended voices removed, each voice stopped or continued, the
	// waiting plays started, and the state `Complete` once the last voice has ended.

	@:allow(helix.gyre)
	function update():Void {
		var i = voices.length;
		while (i-- > 0)
			if (!voices[i].playing)
				voices.splice(i, 1);
		apply();
		startWaiting();
		if (state == Playing && voices.length == 0 && waiting == 0)
			state = Complete;
	}

	// Whether the voices are stopped by the window's hiding, or by the scene's pause for a pausable player.
	function stoppedByScene():Bool
		return scene.owner.windowHidden || (processMode != Always && scene.pausedNow);

	// Each voice paused while the player is paused or stopped by the scene, and continued otherwise.
	function apply():Void {
		var paused = state == Paused || stoppedByScene();
		for (voice in voices)
			if (voice.paused != paused)
				voice.paused = paused;
	}

	// The waiting plays started once the sound is ready, the player is playing and the scene doesn't stop it. A sound whose load failed
	// discards them, its failure logged by the resources.
	function startWaiting():Void {
		if (waiting == 0 || state != Playing || stoppedByScene())
			return;
		if (audioStreamHandle.toInt() != 0) {
			if (audioStreamHandle.failed)
				discardWaiting();
			else if (audioStreamHandle.ready) {
				waiting = 0;
				voices.push(configured(audio.playStream(audioStreamHandle.resource, group, loop, volume)));
			}
		} else if (audioDataHandle.toInt() != 0) {
			if (audioDataHandle.failed)
				discardWaiting();
			else if (audioDataHandle.ready) {
				var data = audioDataHandle.resource;
				for (_ in 0...waiting)
					voices.push(configured(audio.play(data, group, loop, volume)));
				waiting = 0;
			}
		} else
			discardWaiting();
	}

	function discardWaiting():Void {
		waiting = 0;
		if (voices.length == 0)
			state = Stopped;
	}

	function configured(voice:Voice):Voice {
		voice.pitch = pitch;
		voice.pan = pan;
		return voice;
	}

	function stopVoices():Void {
		for (voice in voices)
			voice.stop();
		voices.resize(0);
		waiting = 0;
	}

	// Whether a call on a disposed player is refused, logged when it is.
	function refused(call:String):Bool {
		if (!disposed)
			return false;
		Log.error('$call on a disposed AudioPlayer is refused', "gyre");
		return true;
	}

	function set_audioDataHandle(value:ResourceHandle<AudioData>):ResourceHandle<AudioData> {
		if (refused("audioDataHandle") || value.toInt() == audioDataHandle.toInt())
			return audioDataHandle;
		resources.beginUse(value);
		resources.endUse(audioDataHandle);
		return audioDataHandle = value;
	}

	function set_audioStreamHandle(value:ResourceHandle<AudioStream>):ResourceHandle<AudioStream> {
		if (refused("audioStreamHandle") || value.toInt() == audioStreamHandle.toInt())
			return audioStreamHandle;
		if (audioStreamHandle.toInt() != 0) {
			stopVoices();
			state = Stopped;
		}
		resources.beginUse(value);
		resources.endUse(audioStreamHandle);
		return audioStreamHandle = value;
	}

	function set_volume(value:Float):Float {
		volume = value > 0 ? (value < 1 ? value : 1) : 0;
		for (voice in voices)
			voice.volume = volume;
		return volume;
	}

	function set_pitch(value:Float):Float {
		pitch = value > .25 ? (value < 4 ? value : 4) : .25;
		for (voice in voices)
			voice.pitch = pitch;
		return pitch;
	}

	function set_pan(value:Float):Float {
		pan = value > -1 ? (value < 1 ? value : 1) : -1;
		for (voice in voices)
			voice.pan = pan;
		return pan;
	}
}
