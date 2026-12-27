import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.SceneLayer2d;
import helix.gyre.Text2d;
import helix.gyre.UiButton;
import helix.gyre.UiLabel;

/** Demonstrates text in a TrueType font, JetBrains Mono (its license, `OFL.txt`, beside it), in a design of 400 by 300 fitted to the window.

	The font is loaded once and set as the application's default, so every text without a font of its own is drawn in it. Labels at the
	top left are 10 to 48 design pixels high, a button under them is drawn at the font's size, and a `Text2d` turns in a 2D layer. Each is
	sharp, as its glyphs are rasterized at the size they are drawn at. The `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		var application = new Application({title: "Gyre: fonts", designWidth: 400, designHeight: 300});
		application.defaultFontHandle = application.resources.loadFontData("JetBrainsMono.ttf", 20);
		application.run(new FontsScene());
	}
}

/** The scene: labels of four sizes, a button and a text that turns. */
class FontsScene extends Scene {
	final layer = new SceneLayer2d();
	final turning = new Text2d("turning");
	var frames = 0;

	/** Creates the scene, its background blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function enter():Void {
		var top = 10.;
		for (size in [10, 16, 24, 48]) {
			var label = ui.add(new UiLabel('$size pixels'));
			label.size = size;
			label.setRectangle(20, top, 0, 0);
			top += size + 6;
		}
		var button = ui.add(new UiButton("A button"));
		button.setRectangle(20, 150, 140, 36);

		addSceneLayer(layer);
		turning.size = 32;
		turning.color = 0xffe9c46a;
		turning.transform.position.set(290, 220);
		layer.root.add(turning);

		trace("the fonts: four sizes, a button and a text that turns");
	}

	override public function update(delta:Float):Void {
		turning.transform.rotation += delta * .5;
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
