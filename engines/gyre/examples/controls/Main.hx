import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.UiButton;
import helix.gyre.UiLabel;
import helix.gyre.UiSlider;
import helix.gyre.UiStick;

/** Demonstrates Gyre's controls, drawn flat without skins, in a design of 400 by 300 fitted to the window.

	A button at the left counts its presses, by a click, a tap, or Enter while it has the focus. A slider at the right is dragged, or
	moved by Left and Right while it has the focus, and the arrows move the focus between them. A stick covers the bottom third: a finger
	landing there displays it, and moving the finger sets the actions "left", "right", "up" and "down", which the keys' arrows don't, so the
	label reads the stick alone. The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits
	after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: controls", designWidth: 400, designHeight: 300}).run(new ControlsScene());
	}
}

/** The scene: a button, a slider, a stick, and a label stating what they read. */
class ControlsScene extends Scene {
	var presses = 0;
	var frames = 0;
	// The stick's direction, one vector written each frame.
	final direction = new helix.math.Vector2();
	var slider:UiSlider;
	var status:UiLabel;

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		var button = ui.add(new UiButton("Press"));
		button.anchor = Center;
		button.setRectangle(-80, 0, 120, 40);
		button.onPress = () -> presses++;

		slider = ui.add(new UiSlider(0, 1));
		slider.anchor = Center;
		slider.setRectangle(80, 0, 140, 20);
		slider.value = .5;

		var stick = ui.add(new UiStick("left", "right", "up", "down"));
		stick.anchor = Bottom;
		stick.stretch = Width;
		stick.height = 100;

		status = ui.add(new UiLabel(""));
		status.setRectangle(20, 20, 0, 0);

		trace("the controls: a button, a slider and a stick, flat");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
		var stick = application.actions.computeVector("left", "right", "up", "down", direction);
		status.text = 'pressed $presses, slider ${Math.round(slider.value * 100)}%, stick ${Math.round(stick.x * 100)} ${Math.round(stick.y * 100)}';
	}
}
