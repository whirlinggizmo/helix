// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one a line through points in the 2D layer: its segments, their mitred and bevelled joints.
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.Circle2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Line2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;
import helix.math.Vector2;

/** An application on Gyre: 14-2d-circle's scene, with a line through three points (`Line2d`). Its joints are the strokes' code, which a polygon's outline shares. */
@:adds("helix.gyre.Line2d", "helix.gyre.renderer.Strokes2d")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new LineScene());
	}
}

/** The scene: its image and its sheet requested in its preload, then 14-2d-circle's, with a line through three points. */
class LineScene extends Scene {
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
		var ball = world.root.add(new Circle2d(16, 0xffe76f51));
		ball.transform.position.set(200, 300);
		var ring = world.root.add(new Circle2d(40, 0xfff4a261));
		ring.transform.position.set(600, 300);
		ring.outlineWidth = 3;
		var path = world.root.add(new Line2d([new Vector2(100, 100), new Vector2(300, 160), new Vector2(500, 100)]));
		path.width = 4;
		path.color = 0xff2a9d8f;
	}
}
