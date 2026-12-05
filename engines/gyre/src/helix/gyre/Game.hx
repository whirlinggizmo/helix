package helix.gyre;

import helix.math.Random;
import helix.services.assets.Assets;
import helix.services.audio.Audio;
import helix.services.config.Config;
import helix.services.input.Actions;
import helix.services.saves.Saves;
import helix.services.screen.Screen;

/** Represents a game: its window, its loop, its services and the scene being played.

	The application constructs one `Game` and calls `run` with its first scene. The loop is the game's from then on: each frame the
	input is read, `Scene.fixedUpdate` is called once for each fixed step due, `Scene.update` once, and the scene is drawn. A frame's
	time is capped at a quarter of a second, so a frame after a long stall doesn't run a backlog of steps.

	In a page, the frames are requested from the browser, and the WebGL context a phone's browser discards in the background is
	restored on its return: every texture, mesh and shader is created again in place, and the nodes are drawn as before.

	```haxe
	import helix.gyre.Game;

	class Main {
		static function main() {
			new Game({title: "Wardens", designWidth: 1280, designHeight: 720}).run(new TitleScene());
		}
	}
	``` */
extern class Game {
	/** Creates the window and the services. The window opens when `run` is called.

		@param options  The title, the design size and the fixed step. */
	function new(options:GameOptions);

	/** Gets the current scene, or null before `run` is called. */
	var scene(default, null):Scene;

	/** Gets or sets a value indicating whether the game is suspended: how a game is paused as a whole. A single thing is paused
		(`AnimationLayer3D.pause`); the game is suspended. False by default.

		While suspended, frames are still drawn and `Scene.update` is still called with a delta of 0, so a pause menu works. The fixed
		steps aren't run, and the animations and particles of suspendable nodes, the scene's timers and tweens, and every suspendable
		voice are stopped where they are. A voice played while suspended waits to start. The UI isn't suspended.

		The time that passes while suspended is discarded, not run later: each thing's own clock stops, and the game continues where it
		stopped.

		What isn't suspendable continues: a node set so (`Node3D.suspendable`) and every node under it, and a voice or a tween set so
		in its own library (the music, a fade). */
	var suspended(default, set):Bool;

	/** Gets a value indicating whether the game is suspended now, for any reason: by `suspended`, while the window is hidden (a page's
		tab in the background, an app sent to the background), or while it isn't focused when `suspendWhenUnfocused` is set. The game
		is suspended for those as it is for `suspended`, which is left as it is. */
	var suspendedNow(get, never):Bool;

	/** Gets or sets a value indicating whether the game is suspended while its window isn't focused. False by default. */
	var suspendWhenUnfocused:Bool;

	/** Gets the asset service. A scene's assets are loaded through its `Loader` instead, and this is used for other files. */
	var assets(default, null):Assets;

	/** Gets the audio service. Sounds are loaded through a scene's `Loader` and played with `audio.play`. */
	var audio(default, null):Audio;

	/** Gets a value indicating whether the screen has been touched in this run, so touch controls are shown once a player uses
		touch. */
	var touched(get, never):Bool;

	/** Gets the input actions. Each action is bound to keys, gamepad buttons and axes, and on-screen controls, and read by its name
		(`actions.isPressed("pause")`). The UI's actions are bound already: "ui-up", "ui-down", "ui-left", "ui-right" to the arrow keys
		and a gamepad's directional pad, and "ui-press" to Enter, Space and a gamepad's bottom button. */
	var actions(default, null):Actions;

	/** Gets the screen: the design size, its fit to the window, and fullscreen (`screen.requestFullscreen`). */
	var screen(default, null):Screen;

	/** Gets the saves, which are retained between runs: in the browser's storage in a page, and in the user's data directory
		natively. */
	var saves(default, null):Saves;

	/** Gets the run options: the command line natively, and the page's query in a page (`--enemies=200` and `?enemies=200` alike). */
	var config(default, null):Config;

	/** Gets the game's random number generator. It is seeded from the run option `seed` when that is provided, and from the clock
		otherwise. The same seed produces the same numbers on every target. */
	var random(default, null):Random;

	/** Gets the frames drawn a second, averaged over the last half second. */
	var fps(get, never):Float;

	/** Opens the window and starts the loop with the first scene. In a page this returns at once and the loop is run by the browser;
		natively it returns when the game has quit.

		@param first  The first scene. Its assets are loaded before its `enter` is called. */
	function run(first:Scene):Void;

	/** Replaces the current scene at the end of the frame. The current scene's `exit` is called and its nodes are disposed, the next
		scene's assets are loaded, and its `enter` is called.

		@param next  The scene to play.
		@param transition  Optional. How the change is shown. `Cut` by default. */
	function changeScene(next:Scene, ?transition:SceneTransition):Void;

	/** Ends the game at the end of the frame. The current scene's `exit` is called first.

		_Note that a page can't close its own tab: in a page the loop is stopped and the last frame remains on the canvas._ */
	function quit():Void;
}
