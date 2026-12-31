package helix.gyre;

import helix.gyre.renderer.Renderer;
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
import helix.services.models.Models;
import helix.services.saves.Saves;
import helix.services.window.Window;
import helix.services.time.Time;

/** Represents an application: its window, its loop, its services and the scene being played.

	One `Application` is constructed, and `run` is called with its first scene. The loop is owned by the application from then on.
	Each frame the input is read, `Scene.fixedUpdate` is called once for each fixed step due, `Scene.update` is called once, and
	the scene is drawn. A frame's time is capped at a quarter of a second, so a backlog of steps isn't executed after a long stall.

	An application includes only the parts it uses. A service on `Application` is constructed when it is first read, and a part of
	`Resources` when its first load is requested, so an application that never loads a model doesn't include the code that reads one.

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
	/** Opens the window, at the design size natively, and creates the loop. The scenes are played once `run` is called.

		@param options  The title, the design size and the fixed step. */
	public function new(options:ApplicationOptions) {
		this.options = options;
		platform = createPlatform(options);
		var platformWindow = platform.window;
		platformWindow.title = options.title;
		#if !js
		platformWindow.requestSize(options.designWidth, options.designHeight);
		if (!options.resizable) {
			platformWindow.requestMinimumSize(options.designWidth, options.designHeight);
			platformWindow.requestMaximumSize(options.designWidth, options.designHeight);
		}
		#end
		steps = new FixedSteps(options.fixedStep, options.maxStepsPerFrame);
		frameTime = new Time(platform.system);
		playClock = new PlayClock(platform.system);
		resources = new Resources(this);
		renderer = new Renderer(platform.graphics, resources);
	}

	/** Gets the current scene, or null before `run` is called. */
	public var scene(default, null):Scene = null;

	/** Gets or sets a value indicating whether the current scene is paused while the window isn't focused (`Scene.pausedNow`). False
		by default. */
	public var pauseWhenUnfocused:Bool = false;

	/** Gets or sets a value indicating whether a scene's failed loads are displayed on the screen. False by default: a failed load is
		logged with the asset's path and the reason. When it is true, the failures of a scene that isn't entered are also listed at the
		top left of the window, in the built-in font, until the next `changeScene`. The list is included in an application only when the
		application sets this. */
	public var failedLoadsDisplayed(get, set):Bool;

	/** Gets the asset service, by which an asset's bytes are read. Resources are requested from `resources` instead. */
	public var assets(get, never):Assets;

	/** Gets the application's resources: the models, images, sounds, fonts and text loaded from its assets. */
	public var resources(default, null):Resources;

	/** Gets or sets the font of text that isn't assigned one, in labels, buttons and `Text2d`s, or `ResourceHandle.none` for the built-in font, the
		default. It is set before `run`, for every scene (`app.defaultFontHandle = app.resources.loadFontData("ui.ttf", 20)`), or at any time after.
		The application retains it. While it loads, that text isn't drawn. */
	public var defaultFontHandle(get, set):ResourceHandle<helix.services.fonts.FontData>;

	/** Gets the group that every sound is played in, directly or through another group. Its volume and `muted` apply to every
		`AudioPlayer`. */
	public var masterAudio(get, never):AudioGroup;

	/** Gets a value indicating whether the screen has been touched in this session. Touch controls are displayed once it is true. */
	public var touched(get, never):Bool;

	/** Gets the pointer: the mouse, or the first finger down. It is read in `Scene.update`. */
	public var pointer(get, never):Pointer;

	/** Gets the input actions. Each action is bound to keys, gamepad buttons and axes, and on-screen controls, and is read by its
		name (`actions.isPressed("pause")`). The first finger down is the mouse's left button too, so a tap is a click, unless it landed
		on a button, a slider or a stick. The UI's actions are bound already. "ui-up", "ui-down", "ui-left" and "ui-right" are bound
		to the arrow keys and a gamepad's directional pad. "ui-press" is bound to Enter, Space and a gamepad's bottom button. */
	public var actions(get, never):Actions;

	/** Gets the window as the application draws in it: the design size, its fit to the window, and fullscreen
		(`window.requestFullscreen`). It is the services' `Window`, over the platform's. */
	public var window(get, never):Window;

	/** Gets the saves, which are retained between sessions: in the browser's storage in a page, and in the user's data directory
		natively. In an application that reads them, they are loaded before the first scene's `preload` is called, so they are read at
		once, and written when the application ends. `saves.flush` writes them sooner. */
	public var saves(get, never):Saves;

	/** Gets the options the application was started with: the command line natively, and the page's query in a page. `--enemies=200`
		and `?enemies=200` are read alike. */
	public var config(get, never):Config;

	/** Gets the application's random number generator. It is seeded from the option `seed` when that is provided, and from the clock
		otherwise. The same seed produces the same numbers on every target. */
	public var random(get, never):Random;

	/** Gets the frames drawn a second, averaged over the last half second. */
	public var fps(get, never):Float;

	/** Gets the graphics settings: the resolution, the antialiasing and the shadows' quality that the scenes are drawn with. */
	public var graphicsSettings(get, never):GraphicsSettings;

	/** Gets what the last frame cost: each part's milliseconds and the counts of what it did, the draws, the bodies, the bones
		(`Performance`). Its figures are replaced each frame, from the frame after its first read. */
	public var performance(get, never):Performance;

	/** Creates a group of sounds, such as the music or the effects, with its own volume. An `AudioPlayer` is assigned it as its
		`group`.

		@param parent  Optional. The group it is under. `masterAudio` by default.
		@return  The group, at volume 1. */
	public function createAudioGroup(?parent:AudioGroup):AudioGroup {
		return useAudio().createGroup(parent);
	}

	/** Starts the loop with the first scene. In a page, this returns at once and each frame is requested from the browser. Natively,
		it returns once the application has quit.

		@param first  The first scene. The resources requested in its `preload` are ready before its `enter` is called. */
	public function run(first:Scene):Void {
		start(first);
		#if js
		var step:Float->Void = null;
		// A frame the browser offers while the GPU is behind is skipped.
		step = _ -> if (!platform.graphics.canBeginFrame() || frame()) js.Browser.window.requestAnimationFrame(step) else drain();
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

	/** Replaces the current scene at the end of the frame. The next scene's `preload` is called, and the current scene plays on while
		the resources it requested load. Then the current scene's `exit` is called and its nodes and audio players are disposed, and the
		next scene's `enter` is called. A resource that both scenes request isn't loaded again.

		A `Fade` starts at once: over its first half the view is covered by its color as the current scene plays, and the scene changes
		once the color covers the view and the next scene's resources are ready, the color retained while they load. Over its second
		half the color uncovers the next scene. When the next scene's load fails, the color uncovers the current scene. With
		`failedLoadsDisplayed` set, the failed loads are listed over it until the next `changeScene`.

		@param next  The scene to play.
		@param transition  Optional. How the change is displayed. `Cut` by default. */
	public inline function changeScene(next:Scene, ?transition:SceneTransition):Void {
		// Inlined, so an application whose transitions are constant links the Fade only when it names one.
		if (transition != null)
			switch transition {
				case Fade(seconds, color):
					SceneFade.start(this, seconds, color);
				case Cut:
			}
		request(next);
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

	// What the application is constructed over: the target's adapters, or a test's fakes, constructed with the application's options.
	@:allow(helix.gyre)
	static var createPlatform:ApplicationOptions->ApplicationPlatform = ApplicationPlatform.create;

	// The UI's input, installed by the first button, slider or stick: the pointer's presses, the focus and the controls' actions, read
	// before a frame's fixed steps. Without an initial value, as the hooks below.
	@:allow(helix.gyre)
	static var updateUi:Null<(application:Application, scene:Scene) -> Void>;

	// What every application installs as it starts, each added by a part's __init__ when the application names that part: the saves
	// loaded, touch's events. Without an initial value, as hxcpp resets a static's initial value after the __init__s.
	static var starting:Null<Array<Application->Void>>;

	@:allow(helix.gyre)
	static function installOnStart(install:Application->Void):Void {
		if (starting == null)
			starting = [];
		starting.push(install);
	}

	// A scene's audio players matched to the pause and the window, and a scene's audio players disposed, each installed by the first
	// AudioPlayer, so an application without one doesn't include the audio. Without an initial value, as the hooks above.
	@:allow(helix.gyre)
	static var updatePlayers:Null<Scene->Void>;
	@:allow(helix.gyre)
	static var disposePlayers:Null<Scene->Void>;

	// The scene's layers' 3D transforms recorded before the last fixed step of a frame (after false) and after it (after true), by which a node
	// moved in fixed steps is drawn between its last two steps. Installed by the first read of a node's drawn place (the camera's
	// follow, project, computeRay, isInView), so an application without one doesn't walk its tree at each step. Without an initial
	// value, as the hooks above.
	@:allow(helix.gyre)
	static var recordSteps:Null<(scene:Scene, after:Bool) -> Void>;

	// Called each frame after the scene's fixed steps, before its update, whether or not a step was due: the fraction of a step drawn now
	// is read, and the layers' cameras' follows applied, so update reads where the nodes and the camera are drawn this frame. Installed with
	// the steps' records, and replaced by one also advancing the 2D clips at the first AnimatedSprite2d. Without an initial value.
	@:allow(helix.gyre)
	static var stepsEnded:Null<Scene->Void>;

	// The posed models of the scene's layers advanced by the frame's game seconds (or its real seconds, for a model running Always) and
	// posed, after update: set by the first read of a model's skeleton (ModelSkeleton.install). Without an initial value, as
	// recordSteps.
	@:allow(helix.gyre)
	static var advanceSkeletons:Null<Scene->Void>;

	// The frame's figures published to the application's performance at its end, installed by its first read (Performance.install), so
	// an application that doesn't read it doesn't contain its averages. Without an initial value, as the hooks above; without a Float
	// parameter, which hxcpp would box: the frame's times are written to Performance.counting first.
	@:allow(helix.gyre)
	static var publishPerformance:Null<Application->Void>;

	// The application's performance, created by its first read.
	@:allow(helix.gyre)
	var measured:Null<Performance>;

	// The emitters of the scene's layers advanced by the frame's game seconds (or its real seconds, for an emitter running Always), after
	// the posed models: set by the first emitter (Emitters.install). Without an initial value, as advanceSkeletons.
	@:allow(helix.gyre)
	static var advanceEmitters:Null<Scene->Void>;

	// The navigation meshes requested built, after update, and those whose node was disposed released: set by the first navigation mesh.
	// Without an initial value, as advanceSkeletons.
	@:allow(helix.gyre)
	static var buildNavigation:Null<() -> Void>;

	// The frame's game seconds, 0 while the scene is paused, which advanceSkeletons and advanceEmitters read.
	@:allow(helix.gyre)
	var gameDelta = 0.;

	final options:ApplicationOptions;
	final platform:ApplicationPlatform;
	// What draws each frame: the view cleared to the scene's background, then the scene's UI.
	@:allow(helix.gyre)
	final renderer:Renderer;
	// The fixed steps: an application with colliders replaces them as it starts (CollisionSteps).
	@:allow(helix.gyre)
	var steps:FixedSteps;
	// The frame's real time, capped at a quarter of a second (`Time.maxDelta`), and the frames a second.
	@:allow(helix.gyre)
	final frameTime:Time;
	// The game's clock, the seconds played, which the scenes' timers and the surface shaders read.
	@:allow(helix.gyre)
	final playClock:PlayClock;
	// What each frame polls after the platform's polled adapters, in the order the parts were installed.
	final polls:Array<Void->Void> = [];
	// What the application's end releases, in the order the parts were installed, released last first.
	final disposals:Array<Void->Void> = [];
	// What the application's end flushes: the saves, once they are installed.
	final endings:Array<Void->Void> = [];
	// Polls the writes still in flight and returns whether any remains, once the saves are installed.
	var writing:Null<Void->Bool> = null;
	// The loads the first scene waits for before its preload: the saves'.
	var startLoads = 0;
	// The parts installed, each constructed by the first call that uses it.
	var installedAssets:Null<Assets> = null;
	var installedImages:Null<Images> = null;
	var installedFonts:Null<Fonts> = null;
	// Whether the default font's use ends with the application, once one was set.
	var defaultFontInstalled = false;
	var installedModels:Null<Models> = null;
	var installedAudio:Null<Audio> = null;
	var installedSaves:Null<Saves> = null;
	var installedActions:Null<Actions> = null;
	var installedWindow:Null<Window> = null;
	var installedConfig:Null<Config> = null;
	// The graphics settings, null while each is at its default.
	@:allow(helix.gyre)
	var installedGraphicsSettings:Null<GraphicsSettings> = null;
	var installedRandom:Null<Random> = null;
	var installedPointer:Null<UiPointer> = null;
	// The pointer the application reads, installed by Pointer.
	var installedScenePointer:Null<Pointer> = null;
	var hidden = false;
	var focused = true;
	var wasTouched = false;
	// Whether the last frame was paused: the next frame's time was spent paused, and is discarded.
	var wasPaused = false;
	// The first scene, until the start's loads are ready.
	var first:Null<Scene> = null;
	// The scene changeScene requested, until the end of the frame.
	var requested:Null<Scene> = null;
	// The next scene, from its preload until its requests are ready.
	var next:Null<Scene> = null;
	var quitting = false;
	var ended = false;
	// The failed loads of the last scene that wasn't entered, each an asset's path and the reason, until the next changeScene.
	@:allow(helix.gyre)
	var failedLoads:Array<String> = [];
	// The Fade in progress, set by SceneFade: advanced by each frame's real seconds, and whether it delays the scene's change.
	@:allow(helix.gyre)
	var advanceFade:Null<Void->Void> = null;
	@:allow(helix.gyre)
	var holdsScene:Null<Void->Bool> = null;
	// The UI's actions, a device of the actions' own that the buttons and sticks set.
	@:allow(helix.gyre)
	var uiActions:Null<UiActions> = null;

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

	function get_failedLoadsDisplayed():Bool
		return renderer.drawFailures != null;

	function set_failedLoadsDisplayed(displayed:Bool):Bool {
		if (displayed)
			helix.gyre.renderer.FailedLoads.install(this);
		else
			renderer.drawFailures = null;
		return displayed;
	}

	function get_touched():Bool {
		ApplicationTouch.install(this);
		return wasTouched;
	}

	function get_pointer():Pointer
		return Pointer.install(this);

	function get_performance():Performance {
		if (measured == null)
			measured = Performance.install(this);
		return measured;
	}

	function get_fps():Float
		return frameTime.fps;

	function get_assets():Assets
		return useAssets();

	function get_masterAudio():AudioGroup
		return useAudio().master;

	function get_graphicsSettings():GraphicsSettings {
		if (installedGraphicsSettings == null)
			installedGraphicsSettings = new GraphicsSettings(renderer);
		return installedGraphicsSettings;
	}

	function get_saves():Saves
		return ApplicationSaves.install(this);

	function get_config():Config {
		if (installedConfig == null)
			installedConfig = new Config(platform.system);
		return installedConfig;
	}

	function get_random():Random {
		if (installedRandom == null)
			installedRandom = new Random(config.hasOption("seed") ? config.getInt("seed", 0) : clockSeed(platform.system));
		return installedRandom;
	}

	function get_window():Window {
		if (installedWindow == null) {
			var window = new Window(platform.window, platform.events, {
				designWidth: options.designWidth,
				designHeight: options.designHeight,
				fit: options.fit
			});
			polls.push(window.poll);
			installedWindow = window;
		}
		return installedWindow;
	}

	// The keyboard, the mouse with the first finger as its left button, and the gamepads, each polled, and the actions over them with the UI's bound.
	function get_actions():Actions {
		if (installedActions != null)
			return installedActions;
		platform.useInput();
		var events = platform.events;
		var keyboard = new Keyboard(events, platform.keyboard);
		var mouse = new PointerMouse(this);
		var gamepads = new Gamepads(events, platform.gamepads);
		polls.push(() -> {
			keyboard.poll();
			mouse.poll();
			gamepads.poll();
		});
		uiActions = new UiActions();
		var actions = new Actions([uiActions, keyboard, gamepads, mouse]);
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
		installedActions = actions;
		return actions;
	}

	// The assets, read from the platform's sources, polled and released at the end.

	@:allow(helix.gyre)
	function useAssets():Assets {
		if (installedAssets == null) {
			var assets = new Assets(platform.useSources());
			polls.push(assets.poll);
			disposals.push(assets.dispose);
			installedAssets = assets;
		}
		return installedAssets;
	}

	// The images, decoded by the platform's decoder.

	@:allow(helix.gyre)
	function useImages():Images {
		if (installedImages == null) {
			var decoder = platform.useImageDecoder();
			var images = new Images(decoder, useAssets());
			polls.push(() -> {
				decoder.poll();
				images.poll();
			});
			disposals.push(images.dispose);
			installedImages = images;
		}
		return installedImages;
	}

	function get_defaultFontHandle():ResourceHandle<helix.services.fonts.FontData>
		return helix.gyre.renderer.DefaultFont.assigned;

	function set_defaultFontHandle(value:ResourceHandle<helix.services.fonts.FontData>):ResourceHandle<helix.services.fonts.FontData> {
		var old = helix.gyre.renderer.DefaultFont.assigned;
		if (value.toInt() == old.toInt())
			return value;
		if (!defaultFontInstalled) {
			defaultFontInstalled = true;
			// The resources are released by then, the font's with them.
			disposals.push(() -> helix.gyre.renderer.DefaultFont.assigned = ResourceHandle.none);
		}
		Resources.beginObjectUse(value);
		helix.gyre.renderer.DefaultFont.assigned = value;
		Resources.endObjectUse(old);
		return value;
	}

	// The fonts, rasterized by the platform's rasterizer.

	@:allow(helix.gyre)
	function useFonts():Fonts {
		if (installedFonts == null) {
			var rasterizer = platform.useRasterizer();
			var fonts = new Fonts(rasterizer, useAssets(), useImages());
			polls.push(rasterizer.poll);
			installedFonts = fonts;
		}
		return installedFonts;
	}

	// The models' readers.

	@:allow(helix.gyre)
	function useModels():Models {
		if (installedModels == null)
			installedModels = new Models(useAssets(), useImages());
		return installedModels;
	}

	// The audio, over the platform's output and decoder.

	@:allow(helix.gyre)
	function useAudio():Audio {
		if (installedAudio == null) {
			platform.useAudio();
			var output = platform.output, decoder = platform.audioDecoder;
			var audio = new Audio(output, decoder, useAssets(), platform.system);
			polls.push(() -> {
				decoder.poll();
				output.poll();
				audio.poll();
			});
			disposals.push(() -> {
				audio.dispose();
				output.dispose();
			});
			installedAudio = audio;
		}
		return installedAudio;
	}

	// The saves, written to the platform's data directory: loaded as the first scene waits, polled, flushed at the end and released.

	@:allow(helix.gyre)
	function useSaves():Saves {
		if (installedSaves != null)
			return installedSaves;
		var saves = new Saves(platform.useSaveFiles());
		installedSaves = saves;
		startLoads++;
		saves.load(() -> startLoads--, why -> {
			Log.warn('the saves weren\'t loaded, and start empty: $why', "gyre");
			startLoads--;
		});
		polls.push(saves.poll);
		endings.push(() -> saves.flush());
		writing = () -> {
			saves.poll();
			return saves.pending;
		};
		disposals.push(saves.dispose);
		return saves;
	}

	// The pointer a UI node's `hovered` reads: the mouse's and touch's adapters, and where the mouse and the fingers are, polled each
	// frame and read in this frame's events at once.

	@:allow(helix.gyre)
	function usePointer():UiPointer {
		if (installedPointer == null) {
			platform.useMouse();
			platform.useTouch();
			var pointer = new UiPointer(platform.events, window);
			polls.push(pointer.poll);
			pointer.poll();
			installedPointer = pointer;
		}
		return installedPointer;
	}

	// Touch's adapter, which adds its events to the frame's.

	@:allow(helix.gyre)
	function useTouch():Void
		platform.useTouch();

	// Starts the application with its first scene, entered once the start's loads are ready and its preload's requests are.

	@:allow(helix.gyre)
	function start(first:Scene):Void {
		if (first == null)
			throw 'run requires the first scene, not null';
		if (this.first != null || scene != null || next != null)
			throw 'run is called once';
		this.first = first;
		if (starting != null)
			for (install in starting)
				install(this);
	}

	// The next scene requested, played from the end of the frame; the failed loads listed until then are cleared.

	@:allow(helix.gyre)
	function request(next:Scene):Void {
		if (next == null)
			throw 'changeScene requires a scene, not null';
		failedLoads = [];
		requested = next;
	}

	// Executes one frame: the input and the services polled, the scene's fixed steps and its update, the view cleared to its
	// background and the scene's UI drawn, and at the end the scene changed or the application ended. Returns false once it has ended.

	@:allow(helix.gyre)
	function frame():Bool {
		if (ended)
			return false;
		var frameStart = Performance.now();
		poll();
		if (advanceFade != null)
			advanceFade();
		var pausedFrame = scene != null ? scene.pausedNow : pausesScene;
		if (updatePlayers != null) {
			if (scene != null)
				updatePlayers(scene);
			if (next != null)
				updatePlayers(next);
		}
		// The game's clock: a frame after a paused one is discarded too, as its time was spent paused.
		var delta = pausedFrame || wasPaused ? 0 : frameTime.realDelta;
		wasPaused = pausedFrame;
		playClock.seconds += delta;
		if (scene != null) {
			running(scene);
			if (updateUi != null)
				updateUi(this, scene);
			scene.time.poll();
			var due = steps.advance(delta);
			Performance.counting.physicsStepCount += due;
			for (step in 0...due) {
				if (step == due - 1 && recordSteps != null)
					recordSteps(scene, false);
				var stepStart = Performance.now();
				scene.fixedUpdate(options.fixedStep);
				Performance.counting.updateTime += Performance.now() - stepStart;
			}
			if (due > 0 && recordSteps != null)
				recordSteps(scene, true);
			if (stepsEnded != null)
				stepsEnded(scene);
			var updateStart = Performance.now();
			if (!pausedFrame)
				scene.tweens.update(delta);
			scene.uiTweens.update(frameTime.realDelta);
			scene.update(delta);
			var animationStart = Performance.now();
			Performance.counting.updateTime += animationStart - updateStart;
			gameDelta = delta;
			if (advanceSkeletons != null) {
				advanceSkeletons(scene);
				Performance.counting.animationTime += Performance.now() - animationStart;
			}
			if (advanceEmitters != null)
				advanceEmitters(scene);
			if (buildNavigation != null)
				buildNavigation();
			running(null);
		}
		var drawFrameTime = 0.;
		if (!hidden) {
			var shown = scene != null ? scene : next != null ? next : first;
			var drawStart = Performance.now();
			renderer.drawFrame(scene, shown != null ? shown.background : 0xff000000, platform.window.framebufferWidth, platform.window.framebufferHeight);
			drawFrameTime = Performance.now() - drawStart;
		}
		var running = endFrame();
		if (publishPerformance != null) {
			Performance.counting.frameTime = Performance.now() - frameStart;
			Performance.counting.drawTime = drawFrameTime;
			publishPerformance(this);
		}
		return running;
	}

	// The scene whose code runs from now, or null after it: its requests are the resources', and an audio player created is its own.
	function running(code:Null<Scene>):Void {
		Scene.running = code;
		resources.requesting = code != null ? code.requests : 0;
	}

	// The platform and the services polled, and the frame's events read.
	function poll():Void {
		var events = platform.events;
		events.poll();
		pollServices();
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
				case GraphicsRestored:
					renderer.restored();
				case _:
			}
		resources.poll();
	}

	// The platform's polled adapters, then each installed part.

	@:allow(helix.gyre)
	function pollServices():Void {
		for (polled in platform.polled)
			polled.poll();
		for (poll in polls)
			poll();
	}

	// The end of a frame: the application ended, or the next scene's preload called, or the next scene entered once its requests are
	// ready.
	function endFrame():Bool {
		if (quitting) {
			end();
			return false;
		}
		if (first != null && startLoads == 0) {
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
				failedLoads = failures;
				discard(next);
				next = null;
			} else if (failures != null && (holdsScene == null || !holdsScene())) {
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
		if (disposePlayers != null)
			disposePlayers(left);
		for (layer in left.sceneLayers)
			layer.disposeNodes();
		left.ui.dispose();
		left.time.dispose();
		left.tweens.cancelAll();
		left.uiTweens.cancelAll();
		resources.endSceneRequests(left.requests);
	}

	// A scene that wasn't entered: its audio players disposed, its timers cancelled and its requests ended.
	function discard(unentered:Scene):Void {
		if (disposePlayers != null)
			disposePlayers(unentered);
		unentered.time.dispose();
		resources.endSceneRequests(unentered.requests);
	}

	// The current scene exited, the next scene's requests ended, every resource released and the saves flushed. Each of them runs
	// whether or not one before it failed: a failure is logged and retained, and dispose throws the first once the saves are written.
	function end():Void {
		ended = true;
		if (next != null) {
			var unentered = next;
			next = null;
			ending(() -> discard(unentered));
		}
		if (scene != null) {
			var left = scene;
			ending(() -> leave(left));
		}
		ending(resources.dispose);
		for (flush in endings)
			ending(flush);
	}

	// The first failure of the application's end, thrown by dispose; null while each part succeeded.
	var endFailure:Null<Dynamic> = null;

	// A part of the application's end run, its failure logged and the first retained for dispose.
	function ending(part:Void->Void):Void {
		try
			part()
		catch (e:Dynamic) {
			Log.error('the application\'s end failed: $e', "gyre");
			if (endFailure == null)
				endFailure = e;
		}
	}

	// Polls until the saves are written, then releases the services and the platform and closes the window. In a page, each frame polls
	// once until the saves are written.
	function drain():Void {
		#if js
		if (pollWrites()) {
			js.Browser.window.requestAnimationFrame(_ -> drain());
			return;
		}
		#else
		var until = platform.system.getTime() + 5;
		while (pollWrites() && platform.system.getTime() < until)
			Sys.sleep(.001);
		#end
		dispose();
	}

	// The platform's polled adapters and the saves' writes polled. Returns whether a write remains in flight.

	@:allow(helix.gyre)
	function pollWrites():Bool {
		if (writing == null)
			return false;
		for (polled in platform.polled)
			polled.poll();
		return writing();
	}

	// The parts and the platform released, and the window closed where the application owns one. In a page the graphics are retained,
	// so the last frame remains on the canvas. A failure of the application's end (end) is thrown then.

	@:allow(helix.gyre)
	function dispose():Void {
		var i = disposals.length;
		while (i-- > 0)
			disposals[i]();
		#if !js
		platform.graphics.dispose();
		#end
		platform.events.dispose();
		if (platform.window.canClose())
			platform.window.close();
		if (endFailure != null) {
			var failure = endFailure;
			endFailure = null;
			throw failure;
		}
	}

	// A seed from the clock, for a session without the option `seed`.
	static function clockSeed(system:helix.platform.ISystem):Int {
		var now = Date.now().getTime() + system.getTime() * 1000;
		return Std.int(now % 2147483647);
	}
}
