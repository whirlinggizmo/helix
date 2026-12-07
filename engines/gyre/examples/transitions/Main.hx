import helix.gyre.Application;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.UiLabel;

/** Demonstrates Gyre's Fade transition and its failed-load screen, in a design of 400 by 300 fitted to the window.

	The first scene, red, fades through black to the second, green, as it enters. The second requests a third scene whose preload requests
	an asset that isn't there, so the third isn't entered. The application sets `failedLoadsDisplayed`, so its failed load is listed in a
	dark panel at the top left, over the second scene, until the next scene change. The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page)
	quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		var application = new Application({title: "Gyre: transitions", designWidth: 400, designHeight: 300});
		application.failedLoadsDisplayed = true;
		application.run(new FirstScene());
	}
}

/** A scene that quits after the frame the `quit_after_frame` option names. */
class CountedScene extends Scene {
	static var frames = 0;

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}

/** The first scene: red, faded to the second as it enters. */
class FirstScene extends CountedScene {
	/** Creates the scene. */
	public function new() {
		super();
		background = 0xff9d2a2a;
	}

	override public function enter():Void {
		ui.add(new UiLabel("the first scene")).setRectangle(20, 260, 0, 0);
		application.changeScene(new SecondScene(), Fade(.4, 0xff000000));
		trace("the first scene fades to the second");
	}
}

/** The second scene: green, requesting a scene whose asset is missing. */
class SecondScene extends CountedScene {
	/** Creates the scene. */
	public function new() {
		super();
		background = 0xff2a9d8f;
	}

	override public function enter():Void {
		ui.add(new UiLabel("the second scene")).setRectangle(20, 260, 0, 0);
		application.changeScene(new MissingScene());
		trace("the second scene is entered, and requests a scene whose asset is missing");
	}
}

/** A scene whose preload requests an asset that isn't there, so it isn't entered. */
class MissingScene extends CountedScene {
	/** Creates the scene. */
	public function new() {
		super();
	}

	override public function preload(resources:Resources):Void
		resources.loadImageData("missing.png");
}
