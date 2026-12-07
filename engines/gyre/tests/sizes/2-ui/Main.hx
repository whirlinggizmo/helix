// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a panel and an image loaded from a file: the UI's pass, the quad batch, the panels' nine slices, the images' GPU copies, the assets and the image decoder, and the failed-load screen a load installs with the built-in font it draws in.
import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;

/** An application on Gyre: one scene with a panel and an image in its UI.
	Its image is docs/trials/templates/assets/player.png. */
@:adds("helix.gyre.UiAnchor", "helix.gyre.UiImage", "helix.gyre.UiPanel", "helix.gyre.UiSkin", "helix.gyre.UiStretch", "helix.gyre.renderer.DefaultFont",
	"helix.gyre.renderer.FailedLoads", "helix.gyre.renderer.GpuFonts", "helix.gyre.renderer.GpuImages", "helix.gyre.renderer.NineSlices",
	"helix.gyre.renderer.Program", "helix.gyre.renderer.QuadBatch", "helix.gyre.renderer.Text", "helix.gyre.renderer.UiPass", "helix.services.fonts.FontData",
	"helix.services.fonts.Glyph", "helix.platform.adapters.filesystem.browser", "helix.platform.adapters.http.fetchapi",
	"helix.platform.adapters.imagedecoder.canvas", "helix.services.assets.AssetCache", "helix.services.assets.AssetRequest", "helix.services.assets.Assets",
	"helix.services.assets.CacheDecision", "helix.services.assets.RevalidateCache", "helix.services.assets.ServerSource",
	"helix.services.assets.StoredCopies", "helix.services.images", "helix.services.window", "helix.services.shaders", "helix.services.shaders.compiled")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new UiScene());
	}
}

/** The scene: its image requested in its preload, then a panel and the image placed in its UI. */
class UiScene extends Scene {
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
	}
}
