import helix.gyre.Application;
import helix.gyre.Body2d;
import helix.gyre.Circle2d;
import helix.gyre.Collider2d;
import helix.gyre.SceneLayer2d;
import helix.gyre.Rectangle2d;
import helix.gyre.Scene;
import helix.gyre.Text2d;
import helix.gyre.TileMap2d;
import helix.platform.Key;
import helix.gyre.RectangleShape;
import helix.gyre.CircleShape;

/** Demonstrates Gyre's 2D collision as a small platformer in a design of 400 by 300 fitted to the window: the arrow keys run, and the
	up arrow or Space jumps.

	The ground, the walls and the steps are the tiles of `level.tmj`, created in Tiled, its layer solid. A slope is a turned collider, a
	platform moves to and fro with the player on it, and a thin ledge is one-way: the player jumps up through it and lands on it. The
	coin is a trigger. The player falls through it as the scene begins, then lands. Both are printed. The
	`quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check
	that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: 2D collision", designWidth: 400, designHeight: 300}).run(new PlatformScene());
	}
}

/** The scene: the level and the player in it. */
class PlatformScene extends Scene {
	final world = new SceneLayer2d();
	var player:Player;
	var platform:Block;
	var seconds = 0.;
	var landed = false;
	var frames = 0;

	/** Creates the scene, its background dark blue. */
	public function new() {
		super();
		background = 0xff1d3557;
	}

	override public function preload(resources:helix.gyre.Resources):Void
		resources.loadTileMapData("level.tmj");

	override public function enter():Void {
		var actions = application.actions;
		actions.bind("left", Keyboard(Key.Left));
		actions.bind("right", Keyboard(Key.Right));
		actions.bind("jump", Keyboard(Key.Up), Keyboard(Key.Space));
		addSceneLayer(world);
		var root = world.root;
		var map = root.add(new TileMap2d(application.resources.loadTileMapData("level.tmj")));
		map.findTileLayer("ground").solid = true;
		root.add(new Text2d("arrows and space")).transform.position.set(200, 30);

		var slope = root.add(new Block(120, 20, 0xff588157));
		slope.transform.position.set(340, 262);
		slope.transform.rotation = -.5;
		var ledge = root.add(new Block(70, 6, 0xffe9c46a));
		ledge.transform.position.set(230, 140);
		ledge.oneWay = true;
		platform = root.add(new Block(60, 10, 0xffe76f51));

		var coin = root.add(new Collider2d(new CircleShape(8)));
		coin.add(new Circle2d(8, 0xfff4d35e));
		coin.transform.position.set(40, 160);
		coin.isTrigger = true;
		coin.onEnter = other -> if (other == player) {
			trace("the coin is collected");
			coin.dispose();
		};

		player = root.add(new Player());
		player.transform.position.set(40, 130);
	}

	override public function fixedUpdate(step:Float):Void {
		seconds += step;
		platform.transform.position.set(150 + 50 * Math.sin(seconds), 210);
	}

	override public function update(delta:Float):Void {
		// The velocity is set here, where a key pressed is read once, and the body moves in the next step.
		var actions = application.actions;
		player.velocity.x = actions.getAxis("left", "right") * 120;
		// A jump is allowed a tenth of a second after walking off a ledge, and not again in the air.
		if (player.airTime < .1 && actions.isPressed("jump"))
			player.velocity.y = -360;
		if (player.grounded && !landed) {
			landed = true;
			trace('landed at ${Math.round(player.transform.position.x)}, ${Math.round(player.transform.position.y)}');
		}
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}

/** The player: a body with gravity, and the rectangle drawn for it. */
class Player extends Body2d {
	/** Creates the player. */
	public function new() {
		super(new RectangleShape(12, 20));
		gravity = 900;
		maxFallSpeed = 500;
		add(new Rectangle2d(12, 20, 0xffe63946));
	}
}

/** A solid rectangle of a color. */
class Block extends Collider2d {
	/** Creates a block.

		@param width  The width.
		@param height  The height.
		@param color  The color, 0xAARRGGBB. */
	public function new(width:Float, height:Float, color:Int) {
		super(new RectangleShape(width, height));
		add(new Rectangle2d(width, height, color));
	}
}
