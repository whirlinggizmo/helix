package helix.gyre;

import helix.math.Random;
import helix.services.assets.Assets;
import helix.services.audio.Audio;
import helix.services.audio.Group;
import helix.services.config.Config;
import helix.services.input.Actions;
import helix.services.saves.Saves;
import helix.services.screen.Screen;

/** Represents a game: its window, its loop, its services and the scene being played.

	The application constructs one `Game` and calls `run` with its first scene. The loop is the game's from then on: each frame the
	input is read, `Scene.fixedUpdate` is called once for each fixed step due, `Scene.update` once, and the scene is drawn.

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

	/** Gets or sets a value indicating whether the game is paused. While paused, the fixed steps aren't run, and the voices,
		animations, particle emitters, tweens and timers of every scene are suspended where they are. `Scene.update` is still called, so a
		pause menu stays live. The voices played in `effects` are suspended; the music, played in another group, isn't. */
	var paused(default, set):Bool;

	/** Gets the asset service. A scene's assets are loaded through its `Loader` instead, and this is used for other files. */
	var assets(default, null):Assets;

	/** Gets the audio service. Sounds are loaded through a scene's `Loader` and played with `audio.play`. */
	var audio(default, null):Audio;

	/** Gets the group sound effects are played in (`audio.play(slash, effects)`). Its voices are suspended while the game is paused. */
	var effects(default, null):Group;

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
