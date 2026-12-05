package helix.gyre;

import helix.services.time.Time;
import helix.tweens.Tweens;

/** Represents one part of an application, such as a game's title, its play or its game over, with the nodes it displays and the
	code that controls it.

	This class is extended, and the methods a scene requires are overridden. Assets are requested in `load`, and each is fully loaded
	when `enter` is called. The application's state is retained in the scene's own fields, not in its nodes. The nodes are only what is
	drawn.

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
	/** Creates a scene. Its nodes are created in `enter`, once the application and the scene's assets are available. */
	function new();

	/** Gets the application playing this scene, or null before the scene is entered. */
	var application(default, null):Application;

	/** Gets the root of the scene's 3D nodes. */
	var root(default, null):Node3D;

	/** Gets the camera the 3D nodes are drawn from. It is a child of `root`. By default it is placed 10 world units above the
		origin, facing down the -z axis. */
	var camera(default, null):CameraNode3D;

	/** Gets the root of the scene's UI, which is drawn over the 3D nodes and laid out in the design size. */
	var ui(default, null):UiNode;

	/** Gets or sets the color the view is cleared to before the 3D nodes are drawn, `0xAARRGGBB`. Dark grey by default. */
	var background:Int;

	/** Gets the scene's timers (`time.after(0.8, strike)`, `time.every(30, raiseCap)`). They are stopped while the application is
		suspended, and cancelled when the scene is exited. */
	var time(default, null):Time;

	/** Gets the scene's tweens. They are stopped while the application is suspended, and disposed when the scene is exited. */
	var tweens(default, null):Tweens;

	/** Requests the scene's assets from the loader. Called before `enter`. Each asset requested here is fully loaded when `enter` is
		called.
		Empty by default.

		@param loader  The loader the assets are requested from. */
	function load(loader:Loader):Void;

	/** Creates the scene's nodes and initializes its state. Called once the scene's assets are loaded. Empty by default. */
	function enter():Void;

	/** Advances the scene's simulation by one fixed step. Called once for each step due, which may be zero or several times a frame.
		It isn't called while the application is suspended. Empty by default.

		@param step  The step's length in seconds, `ApplicationOptions.fixedStep`. */
	function fixedUpdate(step:Float):Void;

	/** Advances what isn't simulated by fixed steps: input that opens menus, the camera, the UI. Called once a frame, also while the
		application is suspended. Empty by default.

		@param delta  The seconds since the last frame, 0 while the application is suspended. */
	function update(delta:Float):Void;

	/** Releases what the scene created outside its nodes. Called when the scene is replaced or the application quits, before the
		scene's nodes are disposed. Empty by default. */
	function exit():Void;
}
