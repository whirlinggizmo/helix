// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a sprite batch of a hundred quads in the 2D layer: the batch's node, its arrays, its records and copies on the GPU, and the batches' program.
import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;

/** An application on Gyre: 9-2d-sprites' scene, a panel and an image in its UI over a 2D layer of three sprites of the image, with a
	sprite batch of a hundred quads of the image added to the layer. Its image is docs/trials/templates/assets/player.png. The rung
	before it proves an application of sprites alone doesn't link the batch or the batches' program. */
@:adds("helix.gyre.BatchFloats", "helix.gyre.BatchInts", "helix.gyre.SpriteBatch2d", "helix.gyre.renderer.BatchQuads")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new BatchScene());
	}
}

/** The scene: its image requested in its preload, then a panel and the image placed in its UI, three sprites of the image in its 2D
	layer, and a batch of a hundred quads of the image in a row, each a tint of its own. */
class BatchScene extends Scene {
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
		var batch = world.root.add(new SpriteBatch2d(application.resources.loadImageData("player.png")));
		batch.quadCount = 100;
		var positions = batch.positions, tints = batch.tints;
		for (i in 0...100) {
			positions[i * 2] = i * 8;
			positions[i * 2 + 1] = 400;
			tints[i] = 0xff000000 | i * 0x020202;
		}
	}
}
