import helix.gyre.Application;
import helix.gyre.Scene;
import helix.platform.Key;

/** Demonstrates Gyre's loop: a window cleared to a scene's background, a second scene entered on a key, and the application suspended
	on another.

	The first scene is blue. Enter or Space (the UI's action "ui-press") enters the second scene, green, and pressing it there enters
	the first again. P suspends the application and resumes it. While suspended, the second scene is grey, and its fixed steps aren't
	executed. Gyre doesn't draw nodes yet, so the view's color is all it displays. The `quit_after_frame` option (`--quit_after_frame=60`
	natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		var application = new Application({title: "Gyre: scenes", designWidth: 800, designHeight: 600});
		application.actions.bind("pause", Keyboard(Key.P));
		application.run(new FirstScene());
	}
}

/** Counts the frames and quits after the option `quit_after_frame`, and toggles the suspension on the action "pause". */
class ExampleScene extends Scene {
	static var frames = 0;

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
		if (application.actions.isPressed("pause"))
			application.suspended = !application.suspended;
	}
}

/** The first scene, blue. */
class FirstScene extends ExampleScene {
	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void
		trace("the first scene: Enter or Space enters the second, P suspends");

	override public function update(delta:Float):Void {
		super.update(delta);
		if (application.actions.isPressed("ui-press"))
			application.changeScene(new SecondScene());
	}
}

/** The second scene, green, grey while the application is suspended. */
class SecondScene extends ExampleScene {
	static inline final PLAYING = 0xff2a9d4a;
	static inline final SUSPENDED = 0xff555555;

	var steps = 0;

	/** Creates the scene, its background green. */
	public function new() {
		super();
		background = PLAYING;
	}

	override public function enter():Void
		trace("the second scene: Enter or Space enters the first, P suspends");

	override public function fixedUpdate(step:Float):Void
		steps++;

	override public function update(delta:Float):Void {
		super.update(delta);
		background = application.suspendedNow ? SUSPENDED : PLAYING;
		if (application.actions.isPressed("ui-press"))
			application.changeScene(new FirstScene());
	}

	override public function exit():Void
		trace('the second scene executed $steps fixed steps');
}
