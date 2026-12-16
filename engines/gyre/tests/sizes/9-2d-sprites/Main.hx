// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before, but this one adds to 2-ui: a 2D layer of three sprites under 2-ui's panel and image, the 2D nodes, their camera at the window's top left, the 2D walk and the sprites' quads, without the 3D tree.
import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;

/** An application on Gyre: one scene with a panel and an image in its UI, over a 2D layer of three sprites of the image. Its image is
	docs/trials/templates/assets/player.png. It builds on 2-ui, not on the rung before it, so its increment over 2-ui is the 2D layer's
	cost, and its declarations are what it links beyond 2-ui, `BlendMode` and `Trig` included, which 3D rungs declared first. It doesn't
	set a z index, sort by y, follow or shake, so it doesn't link the sorts, the follow or the shake. */
@:adds("helix.gyre.BlendMode", "helix.gyre.Camera2d", "helix.gyre.SceneLayer2d", "helix.gyre.Node2d", "helix.gyre.Sprite2d", "helix.gyre.renderer.Walk2d",
	"helix.math.Matrix3", "helix.math.Transform2d", "helix.math.Trig", "helix.math.Vector2")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new SpritesScene());
	}
}

/** The scene: its image requested in its preload, then a panel and the image placed in its UI, and three sprites of the image in its 2D
	layer. */
class SpritesScene extends Scene {
	// The scene's 2D layer: its nodes and its camera.
	final world = new SceneLayer2d();

	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void
		resources.loadImageData("player.png");

	override public function enter():Void {
		addSceneLayer(world);
		var panel = ui.add(new UiPanel());
		panel.setRectangle(20, 20, 120, 60);
		panel.color = 0xff800000;
		var image = ui.add(new UiImage(application.resources.loadImageData("player.png")));
		image.setRectangle(20, 160, 64, 64);
		for (i in 0...3) {
			var sprite = world.root.add(new Sprite2d(application.resources.loadImageData("player.png")));
			sprite.transform.position.set(300 + i * 100, 200);
		}
	}
}
