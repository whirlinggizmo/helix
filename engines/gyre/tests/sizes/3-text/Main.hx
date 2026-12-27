// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a label in the built-in font: the label, its layout, the built-in font and the fonts' GPU copies.
import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;

/** An application on Gyre: one scene with a panel, an image and a label in its UI.
	Its image is docs/trials/templates/assets/player.png. */
@:adds("helix.gyre.UiLabel", "helix.gyre.UiText", "helix.gyre.renderer.DefaultFont", "helix.gyre.renderer.GpuFonts", "helix.gyre.renderer.SharpGlyph",
	"helix.gyre.renderer.SharpGlyphs", "helix.gyre.renderer.Text", "helix.gyre.renderer.TextLayout", "helix.services.fonts.FontData",
	"helix.services.fonts.Glyph")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new TextScene());
	}
}

/** The scene: its image requested in its preload, then a panel, the image and a label placed in its UI. */
class TextScene extends Scene {
	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void
		resources.loadImageData("player.png");

	override public function enter():Void {
		var panel = ui.add(new UiPanel());
		panel.setRectangle(20, 20, 120, 60);
		panel.color = 0xff800000;
		var image = ui.add(new UiImage(application.resources.loadImageData("player.png")));
		image.setRectangle(20, 160, 64, 64);
		var label = ui.add(new UiLabel("Wardens"));
		label.setRectangle(20, 260, 0, 0);
	}
}
