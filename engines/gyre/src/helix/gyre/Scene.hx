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
			resources.loadModelData("assets/models/barrel.glb");
		}

		override function enter() {
			root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
		}
	}
	``` */
@:allow(helix.gyre)
class Scene {
	/** Creates a scene. Its nodes are created in `enter`, once the application and the scene's resources are available. */
	public function new() {
		root = new Node3d();
		camera = root.add(new Camera3d());
		camera.scene = this;
		camera.transform.position.set(0, 10, 0);
		ui = new UiNode();
		ui.scene = this;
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

	/** Gets or sets a value indicating whether the scene is paused, which is how a game is paused as a whole. False by default, and
		set to false when the scene is entered.

		While the scene is paused, frames are still drawn and `update` is still called with a delta of 0, so a pause menu's input is
		read. The fixed steps aren't executed. The scene's timers and `tweens` stop, and so do the animations and particles of each node
		whose `Node3d.processMode` is `Pausable`, and the voices of each `AudioPlayer` whose `processMode` is `Pausable`. Each stops
		where it is and continues from there once the pause ends. The time that passes while paused is discarded, not executed later.
		The UI, `uiTweens`, and the nodes and players whose `processMode` is `Always` continue.

		A thing's own `pause` is its own state (`PlayState.Paused`), which the scene's pause doesn't change. */
	public var paused:Bool = false;

	/** Gets a value indicating whether the scene is paused now, for any reason. The reasons are: `paused` is true, the window is hidden
		(a page's tab or a phone's application in the background), or the window isn't focused while `Application.pauseWhenUnfocused` is
		set. Each reason pauses the scene as `paused` does, and the value of `paused` is unchanged. While the window is hidden, the voices
		of every `AudioPlayer` are stopped too, whatever its `processMode`. */
	public var pausedNow(get, never):Bool;

	/** Gets the scene's timers (`time.after(0.8, strike)`, `time.every(30, raiseCap)`). They are read on the game's clock, the seconds
		played, so they stop while the scene is paused, and they are cancelled when the scene is exited. */
	public var time(default, null):Time = null;

	/** Gets the scene's tweens. They are advanced by the seconds played, so they stop while the scene is paused, and they are disposed
		when the scene is exited. */
	public var tweens(default, null):Tweens;

	/** Gets the UI's tweens. They are advanced by the real seconds, so they continue while the scene is paused, as the UI does, such
		as a card sliding in on a pause menu, and they are disposed when the scene is exited. */
	public var uiTweens(default, null):Tweens;

	/** Requests the resources the scene requires before it is entered. Called before `enter`. Each resource requested here is ready
		when `enter` is called. A failed load prevents the scene from being entered, and the asset's path and the reason are logged,
		and also displayed on the screen when `Application.failedLoadsDisplayed` is set. Empty by default.

		@param resources  The application's resources, which are also available later as `application.resources`. */
	public function preload(resources:Resources):Void {}

	/** Creates the scene's nodes and initializes its state. Called once the resources requested in `preload` are ready. Empty by
		default. */
	public function enter():Void {}

	/** Advances the scene's simulation by one fixed step. Called once for each step due, which may be zero or several times a frame.
		Not called while the scene is paused. Empty by default.

		@param step  The step's length in seconds, `ApplicationOptions.fixedStep`. */
	public function fixedUpdate(step:Float):Void {}

	/** Advances what isn't simulated by fixed steps: input that opens menus, the camera, the UI. Called once a frame, also while the
		scene is paused. Empty by default.

		@param delta  The seconds played since the last frame, 0 while the scene is paused. */
	public function update(delta:Float):Void {}

	/** Releases what the scene created outside its nodes. Called when the scene is replaced or the application quits, before the
		scene's nodes are disposed. Empty by default. */
	public function exit():Void {}

	// The scene whose code runs now: its preload, enter, fixedUpdate, update, exit, or a timer's or tween's callback. An audio player
	// created then belongs to it.
	static var running:Null<Scene> = null;

	// The scene's requests' number in the resources, set as its preload is called.
	var requests = 0;
	// The application playing the scene, set as its preload is called.
	var owner:Null<Application> = null;
	// The audio players the scene created, disposed with it.
	final players:Array<AudioPlayer> = [];

	function get_pausedNow():Bool
		return paused || (owner != null && owner.pausesScene);
}
