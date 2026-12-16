// Gyre's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before, but this one adds to 20-2d-tile-map: bodies and colliders, moved in the fixed steps.
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.Body2d;
import helix.gyre.Circle2d;
import helix.gyre.Collider2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Line2d;
import helix.gyre.ParticleEmitter2d;
import helix.gyre.Polygon2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.Text2d;
import helix.gyre.TileMap2d;
import helix.gyre.UiImage;
import helix.gyre.UiPanel;
import helix.math.Vector2;
import helix.gyre.RectangleShape;
import helix.gyre.CircleShape;

/** An application on Gyre: 20-2d-tile-map's scene, with a body that falls onto a solid collider (`Body2d`, `Collider2d`) and passes
	through a trigger. It builds on 20-2d-tile-map, not on the rung before it, so its increment over that one is the collision's cost. The
	rungs before it don't link the collision. */
@:adds("helix.gyre.Body2d", "helix.gyre.Collider2d", "helix.gyre.CircleShape", "helix.gyre.ColliderShape2d", "helix.gyre.RectangleShape",
	"helix.gyre.collision.ColliderGrid2d", "helix.gyre.collision.Colliders2d", "helix.gyre.collision.CollisionSteps", "helix.gyre.collision.Motion2d",
	"helix.gyre.collision.SolidMove2d", "helix.gyre.collision.SolidSource2d", "helix.gyre.collision.StepPart", "helix.gyre.collision.WorldShape2d")
class Main {
	static function main():Void {
		new Application({title: "sizes", designWidth: 800, designHeight: 450}).run(new CollisionScene());
	}
}

/** The scene: its image, its sheet and its map requested in its preload, then 20-2d-tile-map's nodes, a body and what it meets. */
class CollisionScene extends Scene {
	// The scene's 2D layer: its nodes and its camera.
	final world = new SceneLayer2d();
	var player:Body2d;

	public function new() {
		super();
	}

	override public function preload(resources:helix.gyre.Resources):Void {
		resources.loadImageData("player.png");
		resources.loadSpriteSheet("player.json");
		resources.loadTileMapData("level.tmj");
	}

	override public function enter():Void {
		var resources = application.resources;
		addSceneLayer(world);
		var map = world.root.add(new TileMap2d(resources.loadTileMapData("level.tmj")));
		var walls = map.findTileLayer("walls");
		if (walls != null)
			walls.setCell(2, 3, 1);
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
		var hill = world.root.add(new Polygon2d([
			new Vector2(0, 450),
			new Vector2(120, 330),
			new Vector2(200, 400),
			new Vector2(300, 300),
			new Vector2(400, 450)
		]));
		hill.color = 0xff588157;
		var outline = world.root.add(new Polygon2d([new Vector2(600, 400), new Vector2(700, 400), new Vector2(650, 320)]));
		outline.outlineWidth = 2;
		var sign = world.root.add(new Text2d("HELIX"));
		sign.transform.position.set(400, 60);
		sign.transform.rotation = .1;
		sign.pickable = false;
		var sparks = world.root.add(new ParticleEmitter2d(200));
		sparks.transform.position.set(400, 300);
		sparks.color = 0xffffc040;
		var floor = world.root.add(new Collider2d(new RectangleShape(800, 20)));
		floor.transform.position.set(400, 440);
		var coin = world.root.add(new Collider2d(new CircleShape(10)));
		coin.transform.position.set(400, 300);
		coin.isTrigger = true;
		coin.onEnter = _ -> coin.dispose();
		player = world.root.add(new Body2d(new RectangleShape(16, 24)));
		player.transform.position.set(400, 100);
		player.gravity = 900;
	}

	override public function fixedUpdate(step:Float):Void
		if (player.grounded)
			player.velocity.y = -300;

	override public function update(delta:Float):Void {
		var picked = world.pick(400, 225);
		if (picked != null)
			picked.opacity = .5;
	}
}
