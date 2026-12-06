package helix.gyre;

import helix.math.Random;
import helix.services.assets.Assets;
import helix.services.audio.Audio;
import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.audio.Group;
import helix.services.audio.Voice;
import helix.services.config.Config;
import helix.services.input.Actions;
import helix.services.saves.Saves;
import helix.services.screen.Screen;

/** Represents an application: its window, its loop, its services and the scene being played.

	One `Application` is constructed, and `run` is called with its first scene. The loop is owned by the application from then on.
	Each frame the input is read, `Scene.fixedUpdate` is called once for each fixed step due, `Scene.update` is called once, and
	the scene is drawn. A frame's time is capped at a quarter of a second, so a backlog of steps isn't executed after a long stall.

	In a page, the frames are requested from the browser. A phone's browser discards a page's WebGL context in the background. The
	context is restored when the page is displayed again: every texture, mesh and shader is created again in place, and the nodes are
	drawn as before.

	```haxe
	import helix.gyre.Application;

	class Main {
		static function main() {
			new Application({title: "Wardens", designWidth: 1280, designHeight: 720}).run(new TitleScene());
		}
	}
	``` */
extern class Application {
	/** Creates the window and the services. The window is opened when `run` is called.

		@param options  The title, the design size and the fixed step. */
	function new(options:ApplicationOptions);

	/** Gets the current scene, or null before `run` is called. */
	var scene(default, null):Scene;

	/** Gets or sets a value indicating whether the application is suspended, which is how a game is paused as a whole. One
		thing, such as an animation layer, is paused. The whole application is suspended. False by default.

		While suspended, frames are still drawn and `Scene.update` is still called with a delta of 0, so a pause menu remains usable.
		The fixed steps aren't executed. The animations and particles of suspendable nodes, the scene's timers and `Scene.tweens`, and
		the voices of `suspendedAudio` are stopped where they are. A voice played in that group while suspended is started when the
		suspension ends. The UI and `Scene.uiTweens` aren't suspended.

		The time that passes while suspended is discarded, not executed later. Each thing's own clock is stopped, and the application
		continues from where it was stopped.

		A node whose `suspendable` is false continues, with every node under it. A voice in a group outside `suspendedAudio` continues,
		such as the music. */
	var suspended(default, set):Bool;

	/** Gets or sets the group whose voices are stopped while the application is suspended. `audio.master` by default, so every voice
		is stopped. A game whose music continues while it's paused plays its effects in a group of its own and sets this to that
		group (`application.suspendedAudio = effects`). While the window is hidden, every voice is stopped, whatever the group. */
	var suspendedAudio:Group;

	/** Gets a value indicating whether the application is suspended now, for any reason. The reasons are: `suspended` is true, the
		window is hidden (a page's tab or a phone's application in the background), or the window isn't focused while
		`suspendWhenUnfocused` is set.
		Each reason suspends the application as `suspended` does. The value of `suspended` isn't changed. */
	var suspendedNow(get, never):Bool;

	/** Gets or sets a value indicating whether the application is suspended while its window isn't focused. False by default. */
	var suspendWhenUnfocused:Bool;

	/** Gets the asset service, by which an asset's bytes are read. Resources are requested from `resources` instead. */
	var assets(default, null):Assets;

	/** Gets the application's resources: the models, images, sounds, fonts and text loaded from its assets. */
	var resources(default, null):Resources;

	/** Gets the audio service: its groups, their volumes and fades. Sounds are requested from `resources` and played with
		`playAudio` and `playAudioStream`. */
	var audio(default, null):Audio;

	/** Plays a sound from its handle. A sound that isn't ready isn't heard: the voice returned has already ended. A sound requested
		during `Scene.load` is ready in `enter`.

		@param audioDataHandle  The sound's handle, from `Resources.loadAudioData` or `Resources.createAudioData`.
		@param group  Optional. The group the voice is played in. `audio.master` when omitted.
		@param loop  Optional. Whether the sound loops. False by default.
		@param volume  Optional. The voice's volume, from 0 to 1. 1 by default.
		@return  The voice. */
	function playAudio(audioDataHandle:ResourceHandle<AudioData>, ?group:Group, loop:Bool = false, volume:Float = 1.):Voice;

	/** Plays a stream from its handle, as music is played. A stream that isn't ready isn't heard: the voice returned has already
		ended. A stream requested during `Scene.load` is ready in `enter`.

		@param audioStreamHandle  The stream's handle, from `Resources.loadAudioStream`.
		@param group  Optional. The group the voice is played in. `audio.master` when omitted.
		@param loop  Optional. Whether the stream loops. False by default.
		@param volume  Optional. The voice's volume, from 0 to 1. 1 by default.
		@return  The voice. */
	function playAudioStream(audioStreamHandle:ResourceHandle<AudioStream>, ?group:Group, loop:Bool = false, volume:Float = 1.):Voice;

	/** Gets a value indicating whether the screen has been touched in this session. Touch controls are displayed once it is true. */
	var touched(get, never):Bool;

	/** Gets the input actions. Each action is bound to keys, gamepad buttons and axes, and on-screen controls, and is read by its
		name (`actions.isPressed("pause")`). The UI's actions are bound already. "ui-up", "ui-down", "ui-left" and "ui-right" are bound
		to the arrow keys and a gamepad's directional pad. "ui-press" is bound to Enter, Space and a gamepad's bottom button. */
	var actions(default, null):Actions;

	/** Gets the screen: the design size, its fit to the window, and fullscreen (`screen.requestFullscreen`). */
	var screen(default, null):Screen;

	/** Gets the saves, which are retained between sessions: in the browser's storage in a page, and in the user's data directory
		natively. They are loaded before the first scene's `load` is called, so they are read at once, and written when the
		application ends. `saves.flush` writes them sooner. */
	var saves(default, null):Saves;

	/** Gets the options the application was started with: the command line natively, and the page's query in a page. `--enemies=200`
		and `?enemies=200` are read alike. */
	var config(default, null):Config;

	/** Gets the application's random number generator. It is seeded from the option `seed` when that is provided, and from the clock
		otherwise. The same seed produces the same numbers on every target. */
	var random(default, null):Random;

	/** Gets the frames drawn a second, averaged over the last half second. */
	var fps(get, never):Float;

	/** Opens the window and starts the loop with the first scene. In a page, this returns at once and each frame is requested from
		the browser. Natively, it returns once the application has quit.

		@param first  The first scene. The resources requested in its `load` are ready before its `enter` is called. */
	function run(first:Scene):Void;

	/** Replaces the current scene at the end of the frame. The current scene's `exit` is called and its nodes are disposed. The
		resources requested in the next scene's `load` are then loaded, and its `enter` is called. A resource that both scenes request
		isn't loaded again.

		@param next  The scene to play.
		@param transition  Optional. How the change is displayed. `Cut` by default. */
	function changeScene(next:Scene, ?transition:SceneTransition):Void;

	/** Ends the application at the end of the frame. The current scene's `exit` is called first.

		_Note that a page can't close its own tab: in a page the loop is stopped and the last frame remains on the canvas._ */
	function quit():Void;
}
