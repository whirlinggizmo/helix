import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.UiBar;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;
import helix.services.images.ImageData;

/** Demonstrates Gyre's UI rectangles: panels filled with a color, an image and a bar, each placed by its anchor and its stretch in a
	design of 400 by 300, fitted to the window.

	A band spans the top, and a card is centred under it with an image at its top left and a bar along its bottom. Left and Right (the UI's
	actions "ui-left" and "ui-right") empty and fill the bar a tenth at a time. The square at the top right is lit while the pointer or a
	finger is over it. The image is created in code, a checkerboard, so the example doesn't ship an asset. The `quit_after_frame` option
	(`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: ui", designWidth: 400, designHeight: 300}).run(new UiScene());
	}
}

/** The scene: a band, a card with an image and a bar, and a square lit under the pointer. */
class UiScene extends Scene {
	static inline final SQUARE = 0xffe76f51;
	static inline final LIT = 0xffffffff;

	var bar:UiBar;
	var square:UiPanel;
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

		var card = ui.add(new UiPanel());
		card.anchor = Center;
		card.setRectangle(0, 0, 200, 120);
		card.color = 0xffe9c46a;

		var checks = application.resources.createImageData(ImageData.checked(64, 64, 16, 16, 0xffe76f51, 0xff2a9d8f));
		var image = card.add(new UiImage(checks));
		image.setRectangle(16, 16, 64, 64);

		bar = card.add(new UiBar());
		bar.anchor = Bottom;
		bar.stretch = Width;
		bar.setRectangle(16, -16, 0, 12);
		bar.value = .6;
		bar.color = 0xfff4a261;
		bar.backgroundColor = 0xff264653;

		square = ui.add(new UiPanel());
		square.anchor = TopRight;
		square.setRectangle(-8, 8, 24, 24);
		square.color = SQUARE;

		trace("the UI: a band, a card with an image and a bar; Left and Right change the bar, and the square lights under the pointer");
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
		var actions = application.actions;
		if (actions.isPressed("ui-left"))
			bar.value -= .1;
		if (actions.isPressed("ui-right"))
			bar.value += .1;
		square.color = square.hovered ? LIT : SQUARE;
	}
}
