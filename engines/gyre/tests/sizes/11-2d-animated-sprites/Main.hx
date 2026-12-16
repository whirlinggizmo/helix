// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one an animated sprite playing a clip of a sheet of equal cells created in code: the sheet, the sprite, the clips' advance after the steps, without a JSON reader.
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;

/** An application on Gyre: 10-2d-sprite-batch's scene, a panel and an image in its UI over a 2D layer of three sprites and a sprite batch
	of the image, with an animated sprite added to the layer, playing a clip of a sheet of equal cells cut from the image
	(`Resources.createSpriteSheet`). Its image is docs/trials/templates/assets/player.png. The rungs before it prove an application of
	sprites alone doesn't link the clips, and this one that a sheet created in code doesn't link Aseprite's reader. */
@:adds("helix.gyre.AnimatedSprite2d", "helix.gyre.SpriteSheet")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new ClipScene());
	}
}

/** The scene: its image requested in its preload, then a panel and the image placed in its UI, three sprites and a batch of a hundred
	quads of the image in its 2D layer, and an animated sprite running through four cells of the image. */
class ClipScene extends Scene {
	// The scene's 2D layer: its nodes and its camera.
	final world = new SceneLayer2d();

	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void
		resources.loadImageData("player.png");

	override public function enter():Void {
		var resources = application.resources;
		addSceneLayer(world);
		var panel = ui.add(new UiPanel());
		panel.setRectangle(20, 20, 120, 60);
		panel.color = 0xff800000;
		var image = ui.add(new UiImage(resources.loadImageData("player.png")));
		image.setRectangle(20, 160, 64, 64);
		for (i in 0...3) {
			var sprite = world.root.add(new Sprite2d(resources.loadImageData("player.png")));
			sprite.transform.position.set(300 + i * 100, 200);
		}
		var batch = world.root.add(new SpriteBatch2d(resources.loadImageData("player.png")));
		batch.quadCount = 100;
		var positions = batch.positions, tints = batch.tints;
		for (i in 0...100) {
			positions[i * 2] = i * 8;
			positions[i * 2 + 1] = 400;
			tints[i] = 0xff000000 | i * 0x020202;
		}
		var sheet = resources.createSpriteSheet(resources.loadImageData("player.png"), 16, 16);
		sheet.resource.addClip("run", [0, 1, 2, 3], 12);
		var runner = world.root.add(new AnimatedSprite2d(sheet));
		runner.transform.position.set(400, 300);
		runner.play("run");
	}
}
