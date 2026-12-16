// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a rectangle filled and one outlined in the 2D layer: the shapes' corners through the node's world and the camera, the quad batch's white texture.
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;

/** An application on Gyre: 12-2d-aseprite-sheet's scene, with a rectangle filled and one outlined (`Rectangle2d`). A rectangle alone doesn't link the circle's, the line's or the polygon's code, which the rungs after it add. */
@:adds("helix.gyre.Rectangle2d", "helix.gyre.renderer.Corners2d")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new RectangleScene());
	}
}

/** The scene: its image and its sheet requested in its preload, then 12-2d-aseprite-sheet's UI and 2D layer, with a rectangle filled and one outlined. */
class RectangleScene extends Scene {
	// The scene's 2D layer: its nodes and its camera.
	final world = new SceneLayer2d();

	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void {
		resources.loadImageData("player.png");
		resources.loadSpriteSheet("player.json");
	}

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
		var hero = world.root.add(new AnimatedSprite2d(resources.loadSpriteSheet("player.json")));
		hero.transform.position.set(500, 300);
		hero.play("run");
		var wall = world.root.add(new Rectangle2d(120, 20, 0xff264653));
		wall.transform.position.set(400, 420);
		var frame = world.root.add(new Rectangle2d(200, 120, 0xffe9c46a));
		frame.transform.position.set(400, 220);
		frame.outlineWidth = 4;
	}
}
