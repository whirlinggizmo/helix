package helix.gyre;

import helix.services.time.Time;
import helix.tweens.Tweens;

/** Represents one part of an application, such as a game's title, its play or its game over, with the nodes it displays and the
	code that controls it.

	This class is extended, and the methods a scene requires are overridden. Resources are requested in `preload`, and each is ready when
	`enter` is called. The application's state is retained in the scene's own fields, not in its nodes. The nodes are only what is
	drawn.

	```haxe
	import helix.gyre.Scene;
	import helix.gyre.Resources;

	class PlayScene extends Scene {
		override function preload(resources:Resources) {
			resources.preload("assets/models/barrel.glb");
		}

		override function enter() {
			root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
		}
	}
	``` */
@:allow(helix.gyre.Application)
class Scene {
	/** Creates a scene. Its nodes are created in `enter`, once the application and the scene's resources are available. */
	public function new() {
		root = new Node3d();
		camera = root.add(new Camera3d());
		camera.transform.position.set(0, 10, 0);
		ui = new UiNode();
		tweens = new Tweens();
		uiTweens = new Tweens();
	}

	/** Gets the application playing this scene, or null before the scene is entered. */
	public var application(default, null):Application = null;

	/** Gets the root of the scene's 3D nodes. */
	public var root(default, null):Node3d;

	/** Gets the camera the 3D nodes are drawn from. It is a child of `root`. By default it is placed 10 world units above the
		origin, facing down the -z axis. */
	public var camera(default, null):Camera3d;

	/** Gets the root of the scene's UI, which is drawn over the 3D nodes and laid out in the design size. */
	public var ui(default, null):UiNode;

	/** Gets or sets the color the view is cleared to before the 3D nodes are drawn, `0xAARRGGBB`. Dark grey by default. */
	public var background:Int = 0xff202020;

	/** Gets the scene's timers (`time.after(0.8, strike)`, `time.every(30, raiseCap)`). They are stopped while the application is
		suspended, and cancelled when the scene is exited. */
	public var time(default, null):Time = null;

	/** Gets the scene's tweens. They are stopped while the application is suspended, and disposed when the scene is exited. */
	public var tweens(default, null):Tweens;

	/** Gets the UI's tweens. They continue while the application is suspended, as the UI does, such as a card sliding in on a pause
		menu, and are disposed when the scene is exited. */
	public var uiTweens(default, null):Tweens;

	/** Requests the resources the scene requires before it is entered. Called before `enter`. Each resource requested here is ready
		when `enter` is called. A failed load prevents the scene from being entered, and the asset's path and the reason are displayed
		on the screen. Empty by default.

		@param resources  The application's resources, which are also available later as `application.resources`. */
	public function preload(resources:Resources):Void {}

	/** Creates the scene's nodes and initializes its state. Called once the resources requested in `preload` are ready. Empty by
		default. */
	public function enter():Void {}

	/** Advances the scene's simulation by one fixed step. Called once for each step due, which may be zero or several times a frame.
		It isn't called while the application is suspended. Empty by default.

		@param step  The step's length in seconds, `ApplicationOptions.fixedStep`. */
	public function fixedUpdate(step:Float):Void {}

	/** Advances what isn't simulated by fixed steps: input that opens menus, the camera, the UI. Called once a frame, also while the
		application is suspended. Empty by default.

		@param delta  The seconds since the last frame, 0 while the application is suspended. */
	public function update(delta:Float):Void {}

	/** Releases what the scene created outside its nodes. Called when the scene is replaced or the application quits, before the
		scene's nodes are disposed. Empty by default. */
	public function exit():Void {}

	// The scene's requests' number in the resources, set as its preload is called.
	var requests = 0;
}
