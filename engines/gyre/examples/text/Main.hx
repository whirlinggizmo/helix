import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;

/** Demonstrates Gyre's labels in its built-in font, at 20 design pixels, in a design of 400 by 300 fitted to the window.

	A band spans the top with a title centred on it. A paragraph under it wraps between words at a width of 360, and starts a new line at
	its line break. A line under it is aligned to the right of the same width, and "HELIX" is at the bottom left. The example doesn't ship
	a font: the built-in font is raylib's bitmap sheet. The `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: text", designWidth: 400, designHeight: 300}).run(new TextScene());
	}
}

/** The scene: a band with a title, a wrapped paragraph, a line aligned right, and a word at the bottom left. */
class TextScene extends Scene {
	var frames = 0;

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		var band = ui.add(new UiPanel());
		band.stretch = Width;
		band.height = 40;
		band.color = 0xff264653;

		var title = band.add(new UiLabel("Text in the built-in font"));
		title.anchor = Center;

		var paragraph = ui.add(new UiLabel("A label wraps between words at its wrap width, and starts a new line at each line break.\nThis is the second paragraph."));
		paragraph.wrapWidth = 360;
		paragraph.setRectangle(20, 60, 0, 0);
		paragraph.color = 0xffe9c46a;

		var right = ui.add(new UiLabel("aligned to the right"));
		right.wrapWidth = 360;
		right.alignment = 1;
		right.setRectangle(20, 200, 0, 0);
		right.color = 0xfff4a261;

		var word = ui.add(new UiLabel("HELIX"));
		word.anchor = BottomLeft;
		word.setRectangle(20, -30, 0, 0);

		trace("the text: a title, a wrapped paragraph, a line aligned right, and a word");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
