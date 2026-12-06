package helix.gyre;

import helix.log.Log;
import helix.math.Random;
import helix.platform.GamepadButton;
import helix.platform.Key;
import helix.services.assets.Assets;
import helix.services.audio.Audio;
import helix.services.audio.AudioGroup;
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
		suspendedAudio = audio.master;
		voices = new SuspendedVoices(audio);
		saves = new Saves(platform.saveFiles);
		resources = new Resources(assets, images, fonts, models, audio);
	}

	/** Gets the current scene, or null before `run` is called. */
	public var scene(default, null):Scene = null;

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
	public var suspended(default, set):Bool = false;

	/** Gets or sets the group whose voices are stopped while the application is suspended. `audio.master` by default, so every voice
		is stopped. A game whose music continues while it's paused plays its effects in a group of its own and sets this to that
		group (`application.suspendedAudio = effects`). While the window is hidden, every voice is stopped, whatever the group. */
	public var suspendedAudio:AudioGroup;

	/** Gets a value indicating whether the application is suspended now, for any reason. The reasons are: `suspended` is true, the
		window is hidden (a page's tab or a phone's application in the background), or the window isn't focused while
		`suspendWhenUnfocused` is set.
		Each reason suspends the application as `suspended` does. The value of `suspended` isn't changed. */
	public var suspendedNow(get, never):Bool;

	/** Gets or sets a value indicating whether the application is suspended while its window isn't focused. False by default. */
	public var suspendWhenUnfocused:Bool = false;

	/** Gets the asset service, by which an asset's bytes are read. Resources are requested from `resources` instead. */
	public var assets(default, null):Assets;

	/** Gets the application's resources: the models, images, sounds, fonts and text loaded from its assets. */
	public var resources(default, null):Resources;

	/** Gets the audio service: its groups, their volumes and fades. Sounds are requested from `resources` and played by an
		`AudioPlayer`. */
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
	// The seconds played, which the scenes' timers read.
	final playClock:PlayClock;
	final voices:SuspendedVoices;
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
	// Whether the last frame was suspended: the next frame's time was spent suspended, and is discarded.
	var wasSuspended = false;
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

	function set_suspended(value:Bool):Bool
		return suspended = value;

	function get_suspendedNow():Bool
		return suspended || hidden || (suspendWhenUnfocused && !focused);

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
		var suspendedFrame = suspendedNow;
		voices.apply(suspendedFrame && !hidden ? suspendedAudio : null, hidden);
		// A frame after a suspended one is discarded too: its time was spent suspended.
		var delta = suspendedFrame || wasSuspended ? 0 : frameTime.realDelta;
		wasSuspended = suspendedFrame;
		playClock.seconds += delta;
		if (scene != null) {
			resources.requesting = scene.requests;
			scene.time.poll();
			for (_ in 0...steps.advance(delta))
				scene.fixedUpdate(options.fixedStep);
			if (!suspendedFrame)
				scene.tweens.update(delta);
			scene.uiTweens.update(frameTime.realDelta);
			scene.update(delta);
			resources.requesting = 0;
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
			resources.requesting = next.requests;
			next.preload(resources);
			resources.requesting = 0;
			if (abandoned != null)
				resources.endSceneRequests(abandoned.requests);
		}
		if (next != null) {
			var failures = resources.sceneFailures(next.requests);
			if (failures != null && failures.length > 0) {
				for (failure in failures)
					Log.error('the scene isn\'t entered, as a resource its preload requested failed to load: $failure', "gyre");
				resources.endSceneRequests(next.requests);
				next.time.dispose();
				next = null;
			} else if (failures != null) {
				var entering = next;
				next = null;
				if (scene != null)
					leave(scene);
				scene = entering;
				steps.reset();
				entering.application = this;
				resources.requesting = entering.requests;
				entering.enter();
				resources.requesting = 0;
			}
		}
		return true;
	}

	// A scene's exit called, its nodes disposed, its timers cancelled and its tweens disposed, then its requests ended.
	function leave(left:Scene):Void {
		resources.requesting = left.requests;
		left.exit();
		resources.requesting = 0;
		left.root.dispose();
		left.ui.dispose();
		left.time.dispose();
		left.tweens.cancelAll();
		left.uiTweens.cancelAll();
		resources.endSceneRequests(left.requests);
	}

	// The current scene exited, the next scene's requests ended, the saves written and every resource released.
	function end():Void {
		ended = true;
		if (next != null) {
			resources.endSceneRequests(next.requests);
			next.time.dispose();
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
