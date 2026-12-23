import haxe.io.Bytes;
import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.ApplicationPlatform;
import helix.gyre.AudioPlayer;
import helix.gyre.Camera3d;
import helix.gyre.FixedSteps;
import helix.gyre.Node3d;
import helix.gyre.PlayState;
import helix.gyre.ProcessMode;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.UiNode;
import helix.log.Log;
import helix.log.LogLevel;
import helix.math.Random;
import helix.platform.GamepadButton;
import helix.platform.Key;
import helix.services.assets.FileSystemSource;
import helix.services.input.Binding;
import helix.tweens.FloatTween;

/** Records the color each frame is cleared to. */
class ClearedGraphics extends FakeGraphics {
	/** Gets the colors the frames were cleared to, in order. */
	public final cleared:Array<Int> = [];

	/** Gets or sets the samples a pixel it grants. */
	public var granted = 1;

	override function get_msaaSampleCount():Int
		return granted;

	override public function beginFrame(width:Int, height:Int, clearColor:Int):Void
		cleared.push(clearColor);
}

/** A scene that records its calls in a log the test reads. */
class LoggedScene extends LayeredScene {
	/** Gets the calls, in order, each the scene's name and the call: "a preload", "a fixedUpdate", "a update 0.25". */
	public static final calls:Array<String> = [];

	/** Gets the scene's name in the log. */
	public final label:String;

	/** Gets the paths its preload requests images of. */
	public final paths:Array<String>;

	/** Gets or sets whether the saves were loaded when its preload was called. */
	public var savesLoaded = false;

	/** Gets or sets a node created in enter, disposed with the scene. */
	public var child:Node3d = null;

	/** Gets or sets a UI node created in enter, disposed with the scene. */
	public var panel:UiNode = null;

	/** Creates a scene named for the log, requesting images of the paths in its preload. */
	public function new(label:String, paths:Array<String>) {
		super();
		this.label = label;
		this.paths = paths;
	}

	override public function preload(resources:Resources):Void {
		calls.push('$label preload');
		for (path in paths)
			resources.loadImageData(path);
	}

	override public function enter():Void {
		savesLoaded = application.saves.loaded;
		calls.push('$label enter');
		child = world.root.add(new Node3d());
		panel = ui.add(new UiNode());
	}

	override public function fixedUpdate(step:Float):Void
		calls.push('$label fixedUpdate');

	override public function update(delta:Float):Void
		calls.push('$label update $delta');

	override public function exit():Void
		calls.push('$label exit');
}

/** A scene whose code is provided by the test: its preload, its enter and its update, each called with the scene. */
class CodeScene extends Scene {
	/** Gets or sets the code called in preload, or null. */
	public var onPreload:CodeScene->Void = null;

	/** Gets or sets the code called in enter, or null. */
	public var onEnter:CodeScene->Void = null;

	/** Gets or sets the code called in update, or null. */
	public var onUpdate:CodeScene->Void = null;

	/** Creates a scene without code. */
	public function new() {
		super();
	}

	override public function preload(resources:Resources):Void
		if (onPreload != null)
			onPreload(this);

	override public function enter():Void
		if (onEnter != null)
			onEnter(this);

	override public function update(delta:Float):Void
		if (onUpdate != null)
			onUpdate(this);
}

/** Checks Gyre's `Application` over the platform's fakes and the services' own, its clock moved by hand: each service installed when
	first read (the actions, the audio by a group, the saves as the application starts), the fixed steps' accumulator
	and its fraction, the frame's time capped at a quarter of a second, the saves loaded before the first scene's preload, the first
	scene entered once its requests are ready, the view cleared to the scene's background, a scene change in its order (the next scene's
	preload, its requests waited for, the current scene's exit, its nodes, timers and tweens, its requests ended, the next scene's enter)
	retaining a resource both request, a failed load preventing the enter, the scene's pause (fixed steps skipped, update with 0, the
	scene's timers and tweens stopped, the UI's tweens continuing, the time paused discarded, `pausedNow` while hidden and while
	unfocused with `pauseWhenUnfocused`, a scene entered unpaused), the random seed from the option `seed`, the UI's actions, `touched`,
	`fps`, and `quit`; the node trees (add, remove, a node moved between parents, dispose, the process mode resolved through the
	parents); and `AudioPlayer` over the services' fake output (its group, its voices, volume, pitch and pan, a play waiting for its sound, the
	scene's pause and its own, `Always`, the hidden window, a stream, `Complete`, dispose, and disposal with its scene). */
@:access(helix.gyre)
@:access(helix.services.audio)
class ApplicationTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-9;

	// The fakes an application is constructed over.
	static var system:FakeSystem;
	static var events:FakeEvents;
	static var graphics:ClearedGraphics;
	static var output:FakeAudio;
	static var files:FakeFileSystem;
	static var saveFiles:FakeFileSystem;

	static function fakes(?options:ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		events = new FakeEvents();
		graphics = new ClearedGraphics();
		output = new FakeAudio();
		files = new FakeFileSystem();
		saveFiles = new FakeFileSystem();
		var devices = new FakeDevices();
		var decoder = new FakeImageDecoder();
		var rasterizer = new FakeFontRasterizer();
		for (path => text in [
			"a.png" => "2x2",
			"shared.png" => "3x3",
			"b.png" => "4x4",
			"bad.png" => "junk",
			"beep.wav" => "beep"
		])
			files.files.set(path, Bytes.ofString(text));
		saveFiles.files.set("saves.json", Bytes.ofString('{"best": 7}'));
		// The window opened with the options' vsync, as the platform's adapters open it.
		var window = new FakeWindow();
		if (options != null)
			window.vsync = options.vsync;
		// The samples requested granted, 4 at most.
		if (options != null)
			graphics.granted = options.msaaSampleCount < 4 ? options.msaaSampleCount : 4;
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			output: output,
			audioDecoder: output,
			imageDecoder: decoder,
			rasterizer: rasterizer,
			saveFiles: saveFiles,
			sources: [new FileSystemSource(files)],
			polled: [files, saveFiles]
		};
	}

	static function steps():Void {
		var steps = new FixedSteps(.1, 8);
		check(steps.advance(.25) == 2 && near(steps.fraction, .5), "two steps of 0.1 in 0.25 s, half a step left");
		check(steps.advance(.05) == 1 && near(steps.fraction, 0), "the half step completes one more");
		check(steps.advance(.1) == 1, "a frame as long as the step is one step");
		check(steps.advance(0) == 0, "a frame of 0 s doesn't step");
		steps.advance(.07);
		steps.reset();
		check(steps.fraction == 0 && steps.advance(.05) == 0, "reset discards what was accumulated");
		var refused = try {
			new FixedSteps(0, 8);
			false;
		} catch (_:Dynamic)
			true;
		check(refused, "a step of 0 is refused");
		var capped = new FixedSteps(.1, 3);
		check(capped.advance(1.05) == 3 && near(capped.fraction, .5), "a slow frame executes the most steps, the rest discarded but the fraction");
		check(capped.advance(.05) == 1, "the next frame steps as usual");
		var none = try {
			new FixedSteps(.1, 0);
			false;
		} catch (_:Dynamic)
			true;
		check(none, "a frame of 0 steps at most is refused");
	}

	static function trees():Void {
		var a = new Node3d(), b = new Node3d(), c = new Node3d();
		check(a.add(b) == b && b.parent == a && a.children[0] == b, "add returns the child and sets its parent");
		c.add(b);
		check(b.parent == c && a.children.length == 0, "a node added elsewhere is removed from its parent first");
		b.name = "leaf";
		a.add(c);
		check(a.findChild("leaf") == b && a.findChildren("leaf").length == 1, "a child found at any depth");
		var cycle = try {
			b.add(a);
			false;
		} catch (_:Dynamic)
			true;
		check(cycle, "a node can't be added under itself");
		a.remove(b);
		check(b.parent == c, "a node that isn't a child is ignored by remove");
		var errors = 0;
		var listener = (level:LogLevel, _:String) -> if (level == LogLevel.Error) errors++;
		Log.listen(listener);
		a.dispose();
		check(c.disposed && b.disposed && a.children.length == 0, "dispose releases the node and every node under it");
		a.add(new Node3d());
		Log.unlisten(listener);
		check(errors == 1 && a.children.length == 0, "a call on a disposed node is refused and logged");
		var camera = new Camera3d();
		camera.fieldOfView = 5;
		camera.followSmoothing = -1;
		check(camera.fieldOfView == 3 && camera.followSmoothing == 0, "the camera's properties are clamped");
		var ui = new UiNode(), label = new UiNode();
		ui.add(label);
		label.opacity = 2;
		check(label.parent == ui && label.opacity == 1, "a UI node's tree, its opacity clamped");
		ui.dispose();
		check(label.disposed && ui.children.length == 0, "a UI node is disposed with its parent");
		var top = new Node3d(),
			middle = top.add(new Node3d()),
			leaf = middle.add(new Node3d());
		check(leaf.processMode == Inherit && leaf.effectiveProcessMode() == Pausable, "a tree left at Inherit runs as Pausable");
		middle.processMode = Always;
		check(leaf.effectiveProcessMode() == Always && top.effectiveProcessMode() == Pausable, "a node inherits the mode above it");
		leaf.processMode = Pausable;
		check(leaf.effectiveProcessMode() == Pausable, "a node's own mode overrides its parent's");
	}

	// One frame, the clock moved first.
	static function frame(app:Application, seconds:Float):Bool {
		system.now += seconds;
		return app.frame();
	}

	// The fake output's voice behind a services' voice.
	static function fake(voice:helix.services.audio.Voice):FakeAudio.FakeVoice
		return output.voices.get(voice.id);

	static function playingCount():Int
		return [for (v in output.voices) if (v.playing) v].length;

	static function players():Void {
		Application.createPlatform = fakes;
		check(new Application({title: "Vsync", designWidth: 320, designHeight: 180}).window.vsync, "a window opens with vsync by default");
		check(!new Application({
			title: "Vsync",
			designWidth: 320,
			designHeight: 180,
			vsync: false
		}).window.vsync, "a window opens without vsync when the options' vsync is false");
		var app = new Application({title: "Players", designWidth: 320, designHeight: 180});
		check(app.installedAudio == null, "the audio isn't installed before a player or a group");
		var songs = app.createAudioGroup();
		check(app.installedAudio != null && songs.parent == app.masterAudio, "a group installs the audio, under masterAudio");
		check(app.createAudioGroup(songs).parent == songs, "a group under another");
		var refused = try {
			new AudioPlayer();
			false;
		} catch (_:Dynamic)
			true;
		check(refused, "a player created outside a scene's code is refused");
		files.files.set("late.wav", Bytes.ofString("late"));
		files.files.set("music.ogg", Bytes.ofString("music"));
		var scene = new CodeScene();
		var shot:AudioPlayer = null,
			music:AudioPlayer = null,
			menu:AudioPlayer = null,
			late:AudioPlayer = null;
		scene.onPreload = s -> {
			shot = new AudioPlayer(app.resources.loadAudioData("beep.wav"));
		};
		scene.onEnter = s -> {
			music = AudioPlayer.fromStream(app.resources.loadAudioStream("music.ogg"));
			menu = new AudioPlayer(shot.audioDataHandle);
			menu.processMode = Always;
			music.group = songs;
		};
		app.start(scene);
		for (_ in 0...8)
			frame(app, .01);
		check(app.scene == scene && shot != null && music != null, "players created in preload and enter");
		check(shot.state == Stopped && shot.audioDataHandle.ready, "a player is created Stopped, its sound ready after preload");

		// Voices, each play another.
		shot.volume = 2;
		shot.pitch = 2;
		shot.pan = -3;
		shot.play();
		shot.play();
		check(shot.voices.length == 2 && playingCount() == 2, "each play of a sound's data starts another voice");
		var first = fake(shot.voices[0]);
		check(first.volume == 1 && first.pitch == 2 && first.pan == -1, "a voice starts at the player's clamped volume, pitch and pan");
		shot.volume = .5;
		check(fake(shot.voices[1]).volume == .5, "a change of volume is heard on the voices playing");
		check(shot.state == Playing, "Playing");

		// The scene's pause.
		scene.paused = true;
		frame(app, .1);
		check(fake(shot.voices[0]).paused && fake(shot.voices[1]).paused, "a pausable player's voices are stopped while the scene is paused");
		check(shot.state == Playing, "its state still reads Playing");
		shot.play();
		check(shot.voices.length == 2 && shot.waiting == 1, "a play while paused waits");
		menu.play();
		check(menu.voices.length == 1 && !fake(menu.voices[0]).paused, "an Always player plays while the scene is paused");
		scene.paused = false;
		frame(app, .1);
		check(shot.voices.length == 3 && !fake(shot.voices[0]).paused, "the pause ends: the voices continue and the waiting play starts");

		// Its own pause.
		shot.pause();
		check(shot.state == Paused && fake(shot.voices[2]).paused, "pause pauses the voices, state Paused");
		scene.paused = true;
		frame(app, .1);
		scene.paused = false;
		frame(app, .1);
		check(shot.state == Paused && fake(shot.voices[0]).paused, "a player paused itself stays paused after the scene's pause");
		shot.resume();
		check(shot.state == Playing && !fake(shot.voices[0]).paused, "resume continues it");

		// The window hidden.
		events.next.push(Hidden);
		frame(app, .1);
		check(fake(menu.voices[0]).paused && fake(shot.voices[0]).paused, "every player's voices are stopped while the window is hidden");
		events.next.push(Shown);
		frame(app, .1);
		check(!fake(menu.voices[0]).paused && !fake(shot.voices[0]).paused, "shown again, they continue");

		// A sound that isn't ready yet, and Complete.
		scene.onUpdate = s -> {
			if (late == null) {
				late = new AudioPlayer(app.resources.loadAudioData("late.wav"));
				late.play();
			}
		};
		frame(app, .1);
		check(late != null && late.state == Playing && late.voices.length == 0, "a play of a sound that isn't ready waits");
		for (_ in 0...6)
			frame(app, .01);
		check(late.voices.length == 1, "and starts once the sound is ready");
		fake(late.voices[0]).playing = false;
		frame(app, .01);
		check(late.state == Complete, "Complete once the last voice has ended");

		// A stream.
		music.loop = true;
		music.play();
		check(music.voices.length == 1 && music.voices[0].stream != null, "a stream plays");
		var firstStream = music.voices[0];
		music.play();
		check(music.voices.length == 1 && music.voices[0] != firstStream && !firstStream.playing, "a stream's play starts its voice again");
		check(fake(music.voices[0]).loop, "loop applies to the voice started");
		check(music.voices[0].group == songs, "a player's voices play in its group");

		// dispose, and the scene's end.
		var data = shot.audioDataHandle;
		var voice = shot.voices[0];
		shot.dispose();
		check(!voice.playing && scene.players.indexOf(shot) < 0, "dispose stops the voices and leaves the scene");
		var errors = 0;
		var listener = (level:LogLevel, _:String) -> if (level == LogLevel.Error) errors++;
		Log.listen(listener);
		shot.play();
		Log.unlisten(listener);
		check(errors == 1, "a call on a disposed player is refused and logged");
		check(data.ready, "the sound is retained while the scene requests it");
		var streamVoice = music.voices[0];
		var next = new CodeScene();
		app.changeScene(next);
		for (_ in 0...4)
			frame(app, .01);
		check(app.scene == next && music.disposed && menu.disposed && !streamVoice.playing, "a scene's players are disposed with it");
		check(try {
			data.ready;
			false;
		} catch (_:Dynamic) true, "and their sounds are released");
	}

	static function main():Void {
		steps();
		trees();
		var errors:Array<String> = [];
		Log.listen((level, line) -> if (level == LogLevel.Error) errors.push(line));
		Application.createPlatform = fakes;
		var calls = LoggedScene.calls;

		check(new Application({
			title: "Tests",
			designWidth: 320,
			designHeight: 180,
			msaaSampleCount: 8
		}).msaaSampleCount == 4, "the samples a pixel are those the platform granted");

		// Construction, the first scene and the saves.
		var app = new Application({
			title: "Tests",
			designWidth: 320,
			designHeight: 180,
			fixedStep: .1
		});
		check(app.scene == null, "the scene is null before run");
		check(app.msaaSampleCount == 1, "a pixel is drawn with 1 sample by default");
		check(app.installedAudio == null && app.installedSaves == null && app.installedActions == null && app.installedWindow == null,
			"a service isn't installed before it is read");
		check(!app.pauseWhenUnfocused, "the window's focus doesn't pause by default");
		var bound = app.actions.getBindings("ui-press");
		check(app.installedActions != null && app.installedAudio == null, "the actions are installed when first read");
		check(bound.filter(b -> b.equals(Binding.Keyboard(Key.Enter))).length == 1, "ui-press is bound to Enter");
		check(bound.filter(b -> b.equals(Binding.Keyboard(Key.Space)) || b.equals(Binding.Gamepad(3, GamepadButton.South))).length == 2,
			"and to Space and a gamepad's bottom button");
		check(app.actions.getBindings("ui-left").filter(b -> b.equals(Binding.Keyboard(Key.Left))).length == 1, "ui-left to the left arrow");
		var a = new LoggedScene("a", ["a.png", "shared.png"]);
		a.background = 0xff112233;
		app.start(a);
		check(app.installedSaves != null, "the saves are installed as the application starts, as it reads them");
		frame(app, .01);
		check(calls.indexOf("a preload") < 0 || app.saves.loaded, "the first scene's preload waits for the saves");
		for (_ in 0...6)
			frame(app, .01);
		check(calls[0] == "a preload" && calls.indexOf("a enter") > 0, "the first scene entered once its requests are ready");
		check(a.savesLoaded && app.saves.getInt("best", 0) == 7, "the saves were loaded before its preload");
		check(app.scene == a && a.application == app, "the scene is current, and has its application");
		check(graphics.cleared[graphics.cleared.length - 1] == 0xff112233, "the view is cleared to the scene's background");

		// Fixed steps and update.
		calls.resize(0);
		// The frames since the enter accumulated part of a step.
		app.steps.reset();
		frame(app, .25);
		check(calls.filter(c -> c == "a fixedUpdate").length == 2, "two fixed steps of 0.1 in a frame of 0.25 s");
		check(calls[calls.length - 1] == "a update 0.25", "update once, after the fixed steps, with the frame's seconds");
		check(near(app.interpolation, .5), "the interpolation fraction is the step's half left over");
		calls.resize(0);
		frame(app, 3);
		check(calls.filter(c -> c == "a fixedUpdate").length == 3, "a stall's frame is capped at 0.25 s: 2.5 steps and the half left");
		check(calls[calls.length - 1] == "a update 0.25", "update receives the capped seconds");

		// The scene's pause.
		var fired = 0;
		a.time.after(.5, () -> fired++);
		var tween = a.tweens.add(new FloatTween(0, 1, 1));
		var uiTween = a.uiTweens.add(new FloatTween(0, 1, 1));
		frame(app, .1);
		check(!a.paused && !a.pausedNow, "the scene isn't paused");
		a.paused = true;
		check(a.pausedNow, "pausedNow follows paused");
		calls.resize(0);
		var before = tween.value;
		for (_ in 0...10)
			frame(app, .1);
		check(calls.filter(c -> c == "a fixedUpdate").length == 0, "the fixed steps aren't executed while paused");
		check(calls.filter(c -> c == "a update 0").length == 10, "update is called with 0 each frame while paused");
		check(fired == 0 && tween.value == before, "the scene's timers and tweens are stopped");
		check(uiTween.value > .9, "the UI's tweens continue");
		a.paused = false;
		calls.resize(0);
		frame(app, .1);
		check(calls.filter(c -> c == "a fixedUpdate").length == 0, "the frame after the pause discards its time");
		frame(app, .1);
		check(calls.filter(c -> c == "a fixedUpdate").length == 1 && fired == 0, "the time continues from where it was stopped");
		for (_ in 0...4)
			frame(app, .1);
		check(fired == 1, "the timer fires after its seconds played");

		// The window hidden, and unfocused.
		events.next.push(Hidden);
		var cleared = graphics.cleared.length;
		calls.resize(0);
		frame(app, .1);
		check(a.pausedNow && !a.paused, "a hidden window pauses the scene, paused unchanged");
		check(calls.filter(c -> c == "a update 0").length == 1, "update receives 0 while hidden");
		check(graphics.cleared.length == cleared, "a hidden window isn't drawn");
		events.next.push(Shown);
		frame(app, .1);
		check(!a.pausedNow, "shown again, the scene isn't paused");
		events.next.push(FocusLost);
		frame(app, .1);
		check(!a.pausedNow, "unfocused doesn't pause by default");
		app.pauseWhenUnfocused = true;
		check(a.pausedNow, "unfocused pauses with pauseWhenUnfocused");
		events.next.push(FocusGained);
		frame(app, .1);
		check(!a.pausedNow, "focused again");

		// touched, fps, random.
		check(!app.touched, "not touched yet");
		events.next.push(TouchDown(1, 10, 10));
		frame(app, .1);
		check(app.touched, "touched once a finger is down");
		check(app.fps > 0, "the frames a second are measured");

		// A scene change.
		var aTimer = a.time.every(1, () -> {});
		a.tweens.add(new FloatTween(0, 1, 10));
		var shared = app.resources.loadImageData("shared.png");
		var sharedImage = shared.resource;
		var own = app.resources.loadImageData("a.png");
		check(shared.ready && own.ready, "the first scene's resources are ready");
		var b = new LoggedScene("b", ["shared.png", "b.png"]);
		b.paused = true;
		app.changeScene(b);
		calls.resize(0);
		frame(app, .1);
		check(calls.indexOf("b preload") > calls.indexOf("a update 0.1"), "the change waits for the end of the frame");
		check(app.scene == a && calls.indexOf("a exit") < 0, "the current scene plays while the next scene's requests load");
		for (_ in 0...6)
			frame(app, .1);
		var order = calls.filter(c -> c.indexOf("update") < 0 && c.indexOf("fixed") < 0);
		check(order.join(",") == "b preload,a exit,b enter", "preload, then the current scene's exit, then the next scene's enter");
		check(app.scene == b && a.child.disposed && a.panel.disposed && a.world.root.disposed, "the scene's nodes are disposed");
		check(aTimer.done && a.tweens.tweenCount == 0, "its timers are cancelled and its tweens disposed");
		check(shared.ready && shared.resource == sharedImage, "a resource both scenes request isn't loaded again");
		check(try {
			own.ready;
			false;
		} catch (_:Dynamic) true, "the current scene's other resources are released");

		check(!b.paused, "a scene entered starts unpaused");

		// A failed load prevents the enter.
		var c = new LoggedScene("c", ["bad.png"]);
		app.changeScene(c);
		calls.resize(0);
		for (_ in 0...6)
			frame(app, .1);
		check(calls.indexOf("c preload") >= 0 && calls.indexOf("c enter") < 0 && calls.indexOf("b exit") < 0, "a failed load prevents the enter");
		check(app.scene == b && errors.filter(e -> e.indexOf("bad.png") >= 0).length == 1, "the path and the reason are logged");

		// quit.
		app.saves.setInt("best", 9);
		app.quit();
		calls.resize(0);
		check(!frame(app, .1), "the frame ends the application");
		check(calls[calls.length - 1] == "b exit" && b.world.root.disposed, "the current scene's exit is called");
		// What drain performs, without a page's frames.
		for (_ in 0...8)
			app.pollWrites();
		check(!app.saves.pending, "the saves are written");
		app.dispose();
		check(saveFiles.files.get("saves.json").toString().indexOf("9") >= 0, "the saves are written as the application ends");
		check(!frame(app, .1), "an ended application doesn't execute frames");

		// The random seed from the option seed.
		var seeded = new Application({title: "Seeded", designWidth: 320, designHeight: 180});
		Application.createPlatform = options -> {
			var platform = fakes(options);
			system.options.set("seed", "42");
			platform;
		};
		var again = new Application({title: "Seeded", designWidth: 320, designHeight: 180});
		var expected = new Random(42).next();
		check(again.random.next() == expected, "the random numbers are seeded from the option seed");
		check(seeded.random != null, "and from the clock without it");

		players();

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
