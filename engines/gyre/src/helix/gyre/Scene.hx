package helix.gyre;

import helix.services.time.Time;
import helix.tweens.Tweens;

/** Represents one part of an application, such as a game's title, its play or its game over, with the nodes it displays and the
	code that controls it.

	This class is extended, and the methods a scene requires are overridden. Resources are requested in `preload`, and each is ready when
	`enter` is called. The application's state is retained in the scene's own fields, not in its nodes. The nodes are only what is
	drawn.

	A scene's nodes are in its layers, each a tree and the camera it is drawn through, a `SceneLayer3d` or a `SceneLayer2d`, and in its `ui`. A scene
	without a layer draws its background and its UI.

	```haxe
	import helix.gyre.SceneLayer3d;
	import helix.gyre.Model3d;
	import helix.gyre.Resources;
	import helix.gyre.Scene;

	class PlayScene extends Scene {
		final world = new SceneLayer3d();

		override function preload(resources:Resources) {
			resources.loadModelData("assets/models/barrel.glb");
		}

		override function enter() {
			addSceneLayer(world);
			world.root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
		}
	}
	``` */
@:allow(helix.gyre)
class Scene {
	/** Creates a scene. Its nodes are created in `enter`, once the application and the scene's resources are available. */
	public function new() {
		sceneLayers = [];
		ui = new UiNode();
		ui.scene = this;
		tweens = new Tweens();
		uiTweens = new Tweens();
	}

	/** Gets the application playing this scene, or null before the scene is entered. */
	public var application(default, null):Application = null;

	/** Gets the scene's layers, drawn first to last. The UI is drawn over them. The array is the scene's own. It is changed only through
		`addSceneLayer` and `removeSceneLayer`. */
	public var sceneLayers(default, null):Array<SceneLayer>;

	/** Gets the root of the scene's UI, which is drawn over the layers and laid out in the design size. */
	public var ui(default, null):UiNode;

	/** Gets or sets the color the view is cleared to before the layers are drawn, `0xAARRGGBB`. Dark grey by default. */
	public var background:Int = 0xff202020;

	/** Gets or sets a value indicating whether the scene is paused, which is how a game is paused as a whole. False by default, and
		set to false when the scene is entered.

		While the scene is paused, frames are still drawn and `update` is still called with a delta of 0, so a pause menu's input is
		read. The fixed steps aren't executed. The scene's timers and `tweens` stop, and so do the animations and particles of each node
		that runs as `Pausable` (`Node3d.processMode`, `SceneLayer.processMode`), and the voices of each `AudioPlayer` whose `processMode` is `Pausable`. Each stops
		where it is and continues from there once the pause ends. The time that passes while paused is discarded, not executed later.
		The UI, `uiTweens`, and the nodes, layers and players whose `processMode` is `Always` continue.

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

	/** Adds a layer above the scene's others, and returns it. A layer already in a scene is removed from that scene first, so a layer
		added again to its own scene is moved above the others.

		@param layer  The layer to add.
		@return  The layer, so that a layer is created, added and assigned in one line. */
	public function addSceneLayer<T:SceneLayer>(layer:T):T {
		var added:SceneLayer = layer;
		if (added.scene != null)
			added.scene.removeSceneLayer(added);
		added.scene = this;
		sceneLayers.push(added);
		added.added();
		return layer;
	}

	/** Removes a layer from the scene. A layer that isn't the scene's is ignored.

		@param layer  The layer to remove. The layer and its nodes aren't disposed, and the layer may be added again. */
	public function removeSceneLayer(layer:SceneLayer):Void {
		if (layer == null || layer.scene != this)
			return;
		sceneLayers.remove(layer);
		layer.scene = null;
	}

	/** Compiles the shaders that the scene's nodes are drawn with, before they are first drawn, so the game doesn't stop for one later. Called in
		`enter` or later, once the scene has its nodes, usually behind a loading screen.

		```haxe
		override public function enter():Void {
			buildHall();
			compileShaders(() -> cover.visible = false);
		}
		```

		Every node in the 3D layers and the UI counts, visible or not: a trail or an emitter that hasn't begun, a light that casts shadows once
		it is shown. A shader is compiled for the lights that cast shadows, the decals and the light volumes there are now, so something that is
		only created later, such as a decal of blood, is added hidden before the call. A debug build logs a shader compiled later.

		In a page several are compiled at once, while the UI is drawn and `update` is called. The 3D layers aren't drawn until all are ready.
		Resources that load meanwhile are waited for.

		@param completed  Optional. Called once every shader is ready.
		@throws String  The scene isn't played: a call before `enter`. */
	public function compileShaders(?completed:Void->Void):Void
		helix.gyre.renderer.SceneShaders.compile(this, completed);

	/** Gets how much of `compileShaders` is done, from 0 to 1, for a loading bar. 1 before the first call. */
	@:allow(helix.gyre)
	public var shaderProgress(default, null):Float = 1;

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
