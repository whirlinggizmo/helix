package helix.gyre;

import helix.services.time.Time;
import helix.tweens.Tweens;

/** Represents one part of a game, such as its title, its play or its game over, with the nodes it displays and the code that runs it.

	A game's scene extends this class and overrides the methods it requires. Its assets are requested in `load`, and they are whole
	when `enter` is called. Game state is retained in the scene's own fields, not in its nodes: the nodes are what's drawn.

	```haxe
	import helix.gyre.Scene;
	import helix.gyre.Loader;
	import helix.gyre.ModelNode3D;
	import helix.services.models.Model3D;

	class PlayScene extends Scene {
		var barrel:Model3D;

		override function load(loader:Loader) {
			barrel = loader.loadModel("assets/models/barrel.glb");
		}

		override function enter() {
			root.add(new ModelNode3D(barrel));
		}
	}
	``` */
extern class Scene {
	/** Creates a scene. Its nodes are created in `enter`, once the game and its assets are available. */
	function new();

	/** Gets the game playing this scene, or null before the scene is entered. */
	var game(default, null):Game;

	/** Gets the root of the scene's 3D nodes. */
	var root(default, null):Node3D;

	/** Gets the camera the 3D nodes are drawn from. It is a child of `root`, looking down the -z axis from 10 units above the
		origin by default. */
	var camera(default, null):CameraNode3D;

	/** Gets the root of the scene's UI, drawn over the 3D nodes and laid out in the design size. */
	var ui(default, null):UiNode;

	/** Gets or sets the color the view is cleared to before the 3D nodes are drawn, `0xAARRGGBB`. Dark grey by default. */
	var background:Int;

	/** Gets the scene's timers (`time.after(0.8, strike)`, `time.every(30, raiseCap)`). They are stopped while the game is suspended, and
		cancelled when the scene is exited. */
	var time(default, null):Time;

	/** Gets the scene's tweens. They are stopped while the game is suspended, and disposed when the scene is exited. */
	var tweens(default, null):Tweens;

	/** Requests the scene's assets from the loader. Called before `enter`; each asset requested here is whole when `enter` is called.
		Empty by default.

		@param loader  The loader the assets are requested from. */
	function load(loader:Loader):Void;

	/** Creates the scene's nodes and starts its state. Called once the scene's assets are loaded. Empty by default. */
	function enter():Void;

	/** Advances the scene's simulation by one fixed step. Called zero or more times a frame, once for each step due, and not called
		while the game is suspended. Empty by default.

		@param step  The step's length in seconds, `GameOptions.fixedStep`. */
	function fixedUpdate(step:Float):Void;

	/** Advances what isn't simulated by fixed steps: input that opens menus, the camera, the UI. Called once a frame, also while the
		game is suspended. Empty by default.

		@param delta  The seconds since the last frame, 0 while the game is suspended. */
	function update(delta:Float):Void;

	/** Releases what the scene created outside its nodes. Called when the scene is replaced or the game quits, before its nodes are
		disposed. Empty by default. */
	function exit():Void;
}
