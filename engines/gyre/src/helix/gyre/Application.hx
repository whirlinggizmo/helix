package helix.gyre;

import helix.log.Log;
import helix.math.Random;
import helix.platform.GamepadButton;
import helix.platform.Key;
import helix.services.assets.Assets;
import helix.services.audio.Audio;
import helix.services.config.Config;
import helix.services.fonts.Fonts;
import helix.services.images.Images;
import helix.services.input.Actions;
import helix.services.input.Binding;
import helix.services.input.Gamepads;
import helix.services.input.Keyboard;
import helix.services.input.Mouse;
import helix.services.input.Touch;
import helix.services.models.Models;
import helix.services.saves.Saves;
import helix.services.screen.Screen;
import helix.services.time.Time;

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
class Application {
	/** Creates the window and the services. The window is opened when `run` is called.

		@param options  The title, the design size and the fixed step. */
	public function new(options:ApplicationOptions) {
		this.options = options;
		platform = createPlatform();
		var system = platform.system;
		var window = platform.window;
		var events = platform.events;
		window.title = options.title;
		#if !js
		window.requestSize(options.designWidth, options.designHeight);
		if (!options.resizable) {
			window.requestMinimumSize(options.designWidth, options.designHeight);
			window.requestMaximumSize(options.designWidth, options.designHeight);
		}
		#end
		steps = new FixedSteps(options.fixedStep);
		frameTime = new Time(system);
		playClock = new PlayClock(system);
		config = new Config(system);
		random = new Random(config.hasOption("seed") ? config.getInt("seed", 0) : clockSeed(system));
		screen = new Screen(window, events, {designWidth: options.designWidth, designHeight: options.designHeight, fit: options.fit});
		keyboard = new Keyboard(events, platform.keyboard);
		mouse = new Mouse(events, platform.mouse);
		gamepads = new Gamepads(events, platform.gamepads);
		touch = new Touch(events, platform.touch);
		actions = new Actions([keyboard, gamepads, mouse]);
		// The UI's actions: the arrow keys, Enter and Space, and each gamepad slot's directional pad and bottom button.
		actions.bind("ui-up", Binding.Keyboard(Key.Up));
		actions.bind("ui-down", Binding.Keyboard(Key.Down));
		actions.bind("ui-left", Binding.Keyboard(Key.Left));
		actions.bind("ui-right", Binding.Keyboard(Key.Right));
		actions.bind("ui-press", Binding.Keyboard(Key.Enter), Binding.Keyboard(Key.Space));
		for (slot in 0...GAMEPAD_SLOTS) {
			actions.bind("ui-up", Binding.Gamepad(slot, GamepadButton.Up));
			actions.bind("ui-down", Binding.Gamepad(slot, GamepadButton.Down));
			actions.bind("ui-left", Binding.Gamepad(slot, GamepadButton.Left));
			actions.bind("ui-right", Binding.Gamepad(slot, GamepadButton.Right));
			actions.bind("ui-press", Binding.Gamepad(slot, GamepadButton.South));
		}
		assets = new Assets(platform.sources);
		images = new Images(platform.imageDecoder, assets);
		fonts = new Fonts(platform.rasterizer, assets, images);
		models = new Models(assets, images);
		audio = new Audio(platform.output, platform.audioDecoder, assets, system);
		saves = new Saves(platform.saveFiles);
		resources = new Resources(assets, images, fonts, models, audio);
	}

	/** Gets the current scene, or null before `run` is called. */
	public var scene(default, null):Scene = null;

	/** Gets or sets a value indicating whether the current scene is paused while the window isn't focused (`Scene.pausedNow`). False
		by default. */
	public var pauseWhenUnfocused:Bool = false;

	/** Gets the asset service, by which an asset's bytes are read. Resources are requested from `resources` instead. */
	public var assets(default, null):Assets;

	/** Gets the application's resources: the models, images, sounds, fonts and text loaded from its assets. */
	public var resources(default, null):Resources;

	/** Gets the audio service: its groups, their volumes and fades. Sounds are requested from `resources` and played by an
		`AudioPlayer`. A voice played through `audio` directly isn't stopped by the scene's pause or by the window's hiding. */
	public var audio(default, null):Audio;

	/** Gets a value indicating whether the screen has been touched in this session. Touch controls are displayed once it is true. */
	public var touched(get, never):Bool;

	/** Gets the input actions. Each action is bound to keys, gamepad buttons and axes, and on-screen controls, and is read by its
		name (`actions.isPressed("pause")`). The UI's actions are bound already. "ui-up", "ui-down", "ui-left" and "ui-right" are bound
		to the arrow keys and a gamepad's directional pad. "ui-press" is bound to Enter, Space and a gamepad's bottom button. */
	public var actions(default, null):Actions;

	/** Gets the screen: the design size, its fit to the window, and fullscreen (`screen.requestFullscreen`). */
	public var screen(default, null):Screen;

	/** Gets the saves, which are retained between sessions: in the browser's storage in a page, and in the user's data directory
		natively. They are loaded before the first scene's `preload` is called, so they are read at once, and written when the
		application ends. `saves.flush` writes them sooner. */
	public var saves(default, null):Saves;

	/** Gets the options the application was started with: the command line natively, and the page's query in a page. `--enemies=200`
		and `?enemies=200` are read alike. */
	public var config(default, null):Config;

	/** Gets the application's random number generator. It is seeded from the option `seed` when that is provided, and from the clock
		otherwise. The same seed produces the same numbers on every target. */
	public var random(default, null):Random;

	/** Gets the frames drawn a second, averaged over the last half second. */
	public var fps(get, never):Float;

	/** Opens the window and starts the loop with the first scene. In a page, this returns at once and each frame is requested from
		the browser. Natively, it returns once the application has quit.

		@param first  The first scene. The resources requested in its `preload` are ready before its `enter` is called. */
	public function run(first:Scene):Void {
		start(first);
		#if js
		var step:Float->Void = null;
		step = _ -> if (frame()) js.Browser.window.requestAnimationFrame(step) else drain();
		// A page's frames stop while its tab is hidden: the frame that delivers the window's hiding is executed at once, so the voices
		// are stopped.
		js.Browser.document.addEventListener("visibilitychange", () -> if (js.Browser.document.hidden && !ended) {
			if (!frame())
				drain();
		});
		js.Browser.window.requestAnimationFrame(step);
		#else
		while (true) {
			if (hidden)
				platform.events.wait(HIDDEN_WAIT);
			if (!frame())
				break;
		}
		drain();
		#end
	}

	/** Replaces the current scene at the end of the frame. The current scene's `exit` is called and its nodes are disposed. The
		resources requested in the next scene's `preload` are then loaded, and its `enter` is called. A resource that both scenes request
		isn't loaded again.

		@param next  The scene to play.
		@param transition  Optional. How the change is displayed. `Cut` by default. */
	public function changeScene(next:Scene, ?transition:SceneTransition):Void {
		if (next == null)
			throw 'changeScene requires a scene, not null';
		switch transition {
			case Fade(_, _):
				Log.warn('the Fade transition is displayed as a Cut until Gyre draws', "gyre");
			case _:
		}
		requested = next;
	}

	/** Ends the application at the end of the frame. The current scene's `exit` is called first.

		_Note that a page can't close its own tab: in a page the loop is stopped and the last frame remains on the canvas._ */
	public function quit():Void {
		quitting = true;
	}

	// The gamepad slots, 0 to 3, whose buttons the UI's actions are bound to.
	static inline final GAMEPAD_SLOTS = 4;

	// How long a native frame waits for an event while the window is hidden, in seconds.
	static inline final HIDDEN_WAIT = .25;

	// What the application is constructed over: the target's adapters, or a test's fakes.
	@:allow(helix.gyre)
	static var createPlatform:Void->ApplicationPlatform = ApplicationPlatform.create;

	final options:ApplicationOptions;
	final platform:ApplicationPlatform;
	final steps:FixedSteps;
	// The frame's real time, capped at a quarter of a second (`Time.maxDelta`), and the frames a second.
	final frameTime:Time;
	// The game's clock, the seconds played, which the scenes' timers read.
	final playClock:PlayClock;
	final keyboard:Keyboard;
	final mouse:Mouse;
	final gamepads:Gamepads;
	final touch:Touch;
	final images:Images;
	final fonts:Fonts;
	final models:Models;
	var hidden = false;
	var focused = true;
	var wasTouched = false;
	// Whether the last frame was paused: the next frame's time was spent paused, and is discarded.
	var wasPaused = false;
	// The first scene, until the saves are loaded.
	var first:Null<Scene> = null;
	var savesLoaded = false;
	// The scene changeScene requested, until the end of the frame.
	var requested:Null<Scene> = null;
	// The next scene, from its preload until its requests are ready.
	var next:Null<Scene> = null;
	var quitting = false;
	var ended = false;

	// The fraction of a fixed step that has passed since the last step, 0 to 1, by which a node moved in fixed steps is drawn between its
	// last two steps.
	@:allow(helix.gyre)
	var interpolation(get, never):Float;

	function get_interpolation():Float
		return steps.fraction;

	// Whether the window pauses the scene: hidden, or unfocused while pauseWhenUnfocused is set.
	@:allow(helix.gyre)
	var pausesScene(get, never):Bool;

	function get_pausesScene():Bool
		return hidden || (pauseWhenUnfocused && !focused);

	// Whether the window is hidden, which stops every audio player's voices.
	@:allow(helix.gyre)
	var windowHidden(get, never):Bool;

	function get_windowHidden():Bool
		return hidden;

	function get_touched():Bool
		return wasTouched;

	function get_fps():Float
		return frameTime.fps;

	// Starts the application with its first scene, entered once the saves are loaded and its preload's requests are ready.

	@:allow(helix.gyre)
	function start(first:Scene):Void {
		if (first == null)
			throw 'run requires the first scene, not null';
		if (this.first != null || scene != null || next != null)
			throw 'run is called once';
		this.first = first;
		saves.load(() -> savesLoaded = true, why -> {
			Log.warn('the saves weren\'t loaded, and start empty: $why', "gyre");
			savesLoaded = true;
		});
	}

	// Executes one frame: the input and the services polled, the scene's fixed steps and its update, the view cleared to its
	// background, and at the end the scene changed or the application ended. Returns false once it has ended.

	@:allow(helix.gyre)
	function frame():Bool {
		if (ended)
			return false;
		poll();
		var pausedFrame = scene != null ? scene.pausedNow : pausesScene;
		if (scene != null)
			updatePlayers(scene);
		if (next != null)
			updatePlayers(next);
		// The game's clock: a frame after a paused one is discarded too, as its time was spent paused.
		var delta = pausedFrame || wasPaused ? 0 : frameTime.realDelta;
		wasPaused = pausedFrame;
		playClock.seconds += delta;
		if (scene != null) {
			running(scene);
			scene.time.poll();
			for (_ in 0...steps.advance(delta))
				scene.fixedUpdate(options.fixedStep);
			if (!pausedFrame)
				scene.tweens.update(delta);
			scene.uiTweens.update(frameTime.realDelta);
			scene.update(delta);
			running(null);
		}
		if (!hidden) {
			var shown = scene != null ? scene : next != null ? next : first;
			var graphics = platform.graphics;
			graphics.beginFrame(platform.window.framebufferWidth, platform.window.framebufferHeight, shown != null ? shown.background : 0xff000000);
			graphics.endFrame();
			graphics.present();
		}
		return endFrame();
	}

	// A scene's audio players matched to the pause and the window: their voices stopped or continued, and their waiting plays started.
	function updatePlayers(of:Scene):Void
		for (player in of.players)
			player.update();

	// The scene whose code runs from now, or null after it: its requests are the resources', and an audio player created is its own.
	function running(code:Null<Scene>):Void {
		Scene.running = code;
		resources.requesting = code != null ? code.requests : 0;
	}

	// The platform and the services polled, and the frame's events read.
	function poll():Void {
		var events = platform.events;
		events.poll();
		for (polled in platform.polled)
			polled.poll();
		platform.imageDecoder.poll();
		platform.rasterizer.poll();
		platform.audioDecoder.poll();
		platform.output.poll();
		keyboard.poll();
		mouse.poll();
		gamepads.poll();
		touch.poll();
		screen.poll();
		assets.poll();
		images.poll();
		audio.poll();
		saves.poll();
		frameTime.poll();
		for (event in events.events)
			switch event {
				case CloseRequested:
					quitting = true;
				case Hidden:
					hidden = true;
				case Shown:
					hidden = false;
				case FocusLost:
					focused = false;
				case FocusGained:
					focused = true;
				case TouchDown(_, _, _):
					wasTouched = true;
				case _:
			}
		resources.poll();
	}

	// The end of a frame: the application ended, or the next scene's preload called, or the next scene entered once its requests are
	// ready.
	function endFrame():Bool {
		if (quitting) {
			end();
			return false;
		}
		if (first != null && savesLoaded) {
			requested = first;
			first = null;
		}
		if (requested != null) {
			var abandoned = next;
			next = requested;
			requested = null;
			next.requests = resources.beginSceneRequests();
			next.time = new Time(playClock);
			next.owner = this;
			running(next);
			next.preload(resources);
			running(null);
			if (abandoned != null)
				discard(abandoned);
		}
		if (next != null) {
			var failures = resources.sceneFailures(next.requests);
			if (failures != null && failures.length > 0) {
				for (failure in failures)
					Log.error('the scene isn\'t entered, as a resource its preload requested failed to load: $failure', "gyre");
				discard(next);
				next = null;
			} else if (failures != null) {
				var entering = next;
				next = null;
				if (scene != null)
					leave(scene);
				scene = entering;
				steps.reset();
				entering.application = this;
				entering.paused = false;
				running(entering);
				entering.enter();
				running(null);
			}
		}
		return true;
	}

	// A scene's exit called, its nodes and audio players disposed, its timers cancelled and its tweens disposed, then its requests ended.
	function leave(left:Scene):Void {
		running(left);
		left.exit();
		running(null);
		disposePlayers(left);
		left.root.dispose();
		left.ui.dispose();
		left.time.dispose();
		left.tweens.cancelAll();
		left.uiTweens.cancelAll();
		resources.endSceneRequests(left.requests);
	}

	// A scene that wasn't entered: its audio players disposed, its timers cancelled and its requests ended.
	function discard(unentered:Scene):Void {
		disposePlayers(unentered);
		unentered.time.dispose();
		resources.endSceneRequests(unentered.requests);
	}

	function disposePlayers(of:Scene):Void
		while (of.players.length > 0)
			of.players[of.players.length - 1].dispose();

	// The current scene exited, the next scene's requests ended, the saves written and every resource released.
	function end():Void {
		ended = true;
		if (next != null) {
			discard(next);
			next = null;
		}
		if (scene != null)
			leave(scene);
		resources.dispose();
		saves.flush();
	}

	// Polls until the saves are written, then releases the services and the platform and closes the window. In a page, each frame polls
	// once until the saves are written.
	function drain():Void {
		#if js
		if (saves.pending) {
			pollWrites();
			js.Browser.window.requestAnimationFrame(_ -> drain());
			return;
		}
		#else
		var until = platform.system.getTime() + 5;
		while (saves.pending && platform.system.getTime() < until) {
			pollWrites();
			Sys.sleep(.001);
		}
		#end
		dispose();
	}

	function pollWrites():Void {
		for (polled in platform.polled)
			polled.poll();
		saves.poll();
	}

	// The services and the platform released, and the window closed where the application owns one. In a page the graphics are
	// retained, so the last frame remains on the canvas.

	@:allow(helix.gyre)
	function dispose():Void {
		saves.dispose();
		audio.dispose();
		images.dispose();
		assets.dispose();
		platform.output.dispose();
		#if !js
		platform.graphics.dispose();
		#end
		platform.events.dispose();
		if (platform.window.canClose())
			platform.window.close();
	}

	// A seed from the clock, for a session without the option `seed`.
	static function clockSeed(system:helix.platform.ISystem):Int {
		var now = Date.now().getTime() + system.getTime() * 1000;
		return Std.int(now % 2147483647);
	}
}
