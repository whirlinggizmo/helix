// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one an animated sprite of a sheet read from Aseprite's JSON: the reader and the JSON's parser.
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;

/** An application on Gyre: 11-2d-animated-sprites' scene, with a second animated sprite playing a tag of a sheet exported by Aseprite
	(`Resources.loadSpriteSheet`), `player.json` beside its image, which isn't shipped: a rung is built, not run. The rung before it proves
	a sheet created in code doesn't link the reader. */
@:adds("helix.gyre.AsepriteReader")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new SheetScene());
	}
}

/** The scene: its image and its sheet requested in its preload, then 11-2d-animated-sprites' UI and 2D layer, and an animated sprite
	playing the sheet's run tag. */
class SheetScene extends Scene {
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
	}
}
