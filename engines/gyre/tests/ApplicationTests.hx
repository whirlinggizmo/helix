import haxe.io.Bytes;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Camera3d;
import helix.gyre.FixedSteps;
import helix.gyre.Node3d;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.UiNode;
import helix.log.Log;
import helix.log.LogLevel;
import helix.math.Random;
import helix.platform.GamepadButton;
import helix.platform.Key;
import helix.services.assets.FileSystemSource;
import helix.services.audio.AudioData;
import helix.services.input.Binding;
import helix.tweens.FloatTween;

/** Records the color each frame is cleared to. */
class ClearedGraphics extends FakeGraphics {
	/** Gets the colors the frames were cleared to, in order. */
	public final cleared:Array<Int> = [];

	override public function beginFrame(width:Int, height:Int, clearColor:Int):Void
		cleared.push(clearColor);
}

/** A scene that records its calls in a log the test reads. */
class LoggedScene extends Scene {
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
		child = root.add(new Node3d());
		panel = ui.add(new UiNode());
	}

	override public function fixedUpdate(step:Float):Void
		calls.push('$label fixedUpdate');

	override public function update(delta:Float):Void
		calls.push('$label update $delta');

	override public function exit():Void
		calls.push('$label exit');
}

/** Checks Gyre's `Application` over the platform's fakes and the services' own, its clock moved by hand: the fixed steps' accumulator
	and its fraction, the frame's time capped at a quarter of a second, the saves loaded before the first scene's preload, the first
	scene entered once its requests are ready, the view cleared to the scene's background, a scene change in its order (the next scene's
	preload, its requests waited for, the current scene's exit, its nodes, timers and tweens, its requests ended, the next scene's enter)
	retaining a resource both request, a failed load preventing the enter, suspension (fixed steps skipped, update with 0, the scene's
	timers and tweens stopped, the UI's tweens continuing, the time suspended discarded, the voices of `suspendedAudio` paused and
	resumed, every voice while hidden, unfocused with `suspendWhenUnfocused`), the random seed from the option `seed`, the UI's actions,
	`touched`, `fps`, and `quit`; and the node trees: add, remove, a node moved between parents, dispose. */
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

	static function fakes():ApplicationPlatform {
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
		return {
			window: new FakeWindow(),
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
		var steps = new FixedSteps(.1);
		check(steps.advance(.25) == 2 && near(steps.fraction, .5), "two steps of 0.1 in 0.25 s, half a step left");
		check(steps.advance(.05) == 1 && near(steps.fraction, 0), "the half step completes one more");
		check(steps.advance(.1) == 1, "a frame as long as the step is one step");
		check(steps.advance(0) == 0, "a frame of 0 s doesn't step");
		steps.advance(.07);
		steps.reset();
		check(steps.fraction == 0 && steps.advance(.05) == 0, "reset discards what was accumulated");
		var refused = try {
			new FixedSteps(0);
			false;
		} catch (_:Dynamic)
			true;
		check(refused, "a step of 0 is refused");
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
	}

	// One frame, the clock moved first.
	static function frame(app:Application, seconds:Float):Bool {
		system.now += seconds;
		return app.frame();
	}

	static function main():Void {
		steps();
		trees();
		var errors:Array<String> = [];
		Log.listen((level, line) -> if (level == LogLevel.Error) errors.push(line));
		Application.createPlatform = fakes;
		var calls = LoggedScene.calls;

		// Construction, the first scene and the saves.
		var app = new Application({
			title: "Tests",
			designWidth: 320,
			designHeight: 180,
			fixedStep: .1
		});
		check(app.scene == null, "the scene is null before run");
		check(app.suspendedAudio == app.audio.master && !app.suspended && !app.suspendedNow, "not suspended, every voice suspendable");
		var bound = app.actions.getBindings("ui-press");
		check(bound.filter(b -> b.equals(Binding.Keyboard(Key.Enter))).length == 1, "ui-press is bound to Enter");
		check(bound.filter(b -> b.equals(Binding.Keyboard(Key.Space)) || b.equals(Binding.Gamepad(3, GamepadButton.South))).length == 2,
			"and to Space and a gamepad's bottom button");
		check(app.actions.getBindings("ui-left").filter(b -> b.equals(Binding.Keyboard(Key.Left))).length == 1, "ui-left to the left arrow");
		var a = new LoggedScene("a", ["a.png", "shared.png"]);
		a.background = 0xff112233;
		app.start(a);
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

		// Suspension.
		var fired = 0;
		a.time.after(.5, () -> fired++);
		var tween = a.tweens.add(new FloatTween(0, 1, 1));
		var uiTween = a.uiTweens.add(new FloatTween(0, 1, 1));
		var effects = app.audio.createGroup();
		var data:AudioData = app.audio.createAudioData(Bytes.alloc(64), 1);
		var shot = app.audio.play(data, effects);
		var music = app.audio.play(data, null);
		var held = app.audio.play(data, effects);
		held.paused = true;
		app.suspendedAudio = effects;
		frame(app, .1);
		app.suspended = true;
		check(app.suspendedNow, "suspendedNow follows suspended");
		calls.resize(0);
		var before = tween.value;
		for (_ in 0...10)
			frame(app, .1);
		check(calls.filter(c -> c == "a fixedUpdate").length == 0, "the fixed steps aren't executed while suspended");
		check(calls.filter(c -> c == "a update 0").length == 10, "update is called with 0 each frame while suspended");
		check(fired == 0 && tween.value == before, "the scene's timers and tweens are stopped");
		check(uiTween.value > .9, "the UI's tweens continue");
		check(shot.paused && !music.paused, "the voices of suspendedAudio are paused, the others continue");
		var late = app.audio.play(data, effects);
		frame(app, .1);
		check(late.paused, "a voice started while suspended waits for the suspension's end");
		app.suspended = false;
		calls.resize(0);
		frame(app, .1);
		check(calls.filter(c -> c == "a fixedUpdate").length == 0, "the frame after the suspension discards its time");
		check(!shot.paused && !late.paused && held.paused, "the voices resume, but one the application paused");
		frame(app, .1);
		check(calls.filter(c -> c == "a fixedUpdate").length == 1 && fired == 0, "the time continues from where it was stopped");
		for (_ in 0...4)
			frame(app, .1);
		check(fired == 1, "the timer fires after its seconds played");

		// The window hidden, and unfocused.
		events.next.push(Hidden);
		var cleared = graphics.cleared.length;
		frame(app, .1);
		check(app.suspendedNow && !app.suspended, "a hidden window suspends the application, suspended unchanged");
		check(shot.paused && music.paused, "every voice is paused while the window is hidden");
		check(graphics.cleared.length == cleared, "a hidden window isn't drawn");
		events.next.push(Shown);
		frame(app, .1);
		check(!app.suspendedNow && !music.paused && !shot.paused, "shown again, the voices resume");
		events.next.push(FocusLost);
		frame(app, .1);
		check(!app.suspendedNow, "unfocused doesn't suspend by default");
		app.suspendWhenUnfocused = true;
		check(app.suspendedNow, "unfocused suspends with suspendWhenUnfocused");
		events.next.push(FocusGained);
		frame(app, .1);
		check(!app.suspendedNow, "focused again");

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
		app.changeScene(b);
		calls.resize(0);
		frame(app, .1);
		check(calls.indexOf("b preload") > calls.indexOf("a update 0.1"), "the change waits for the end of the frame");
		check(app.scene == a && calls.indexOf("a exit") < 0, "the current scene plays while the next scene's requests load");
		for (_ in 0...6)
			frame(app, .1);
		var order = calls.filter(c -> c.indexOf("update") < 0 && c.indexOf("fixed") < 0);
		check(order.join(",") == "b preload,a exit,b enter", "preload, then the current scene's exit, then the next scene's enter");
		check(app.scene == b && a.child.disposed && a.panel.disposed && a.root.disposed, "the scene's nodes are disposed");
		check(aTimer.done && a.tweens.tweenCount == 0, "its timers are cancelled and its tweens disposed");
		check(shared.ready && shared.resource == sharedImage, "a resource both scenes request isn't loaded again");
		check(try {
			own.ready;
			false;
		} catch (_:Dynamic) true, "the current scene's other resources are released");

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
		check(calls[calls.length - 1] == "b exit" && b.root.disposed, "the current scene's exit is called");
		// What drain performs, without a page's frames.
		for (_ in 0...8)
			app.pollWrites();
		check(!app.saves.pending, "the saves are written");
		app.dispose();
		check(saveFiles.files.get("saves.json").toString().indexOf("9") >= 0, "the saves are written as the application ends");
		check(!frame(app, .1), "an ended application doesn't execute frames");

		// The random seed from the option seed.
		var seeded = new Application({title: "Seeded", designWidth: 320, designHeight: 180});
		Application.createPlatform = () -> {
			var platform = fakes();
			system.options.set("seed", "42");
			platform;
		};
		var again = new Application({title: "Seeded", designWidth: 320, designHeight: 180});
		var expected = new Random(42).next();
		check(again.random.next() == expected, "the random numbers are seeded from the option seed");
		check(seeded.random != null, "and from the clock without it");

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
