import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.TileLayer2d;
import helix.gyre.TileMap2d;
import helix.services.images.ImageData;

/** Demonstrates Gyre's `TileMap2d` in a design of 400 by 300 fitted to the window: a map created in Tiled, followed by a camera.

	`level.tmj` is a map of 40 by 24 cells of 16 pixels, its tileset in `tiles.tsj` beside it, cut from `tiles.png`, which is generated
	for this example: grass, a wall, two frames of water and a chest. Its ground layer is grass with a pond of water, an animated tile
	whose two frames alternate every 0.4 seconds, its walls layer a row and a column of walls, and its spawns layer a point named start
	and a chest placed as a tile object. The map is loaded in the scene's preload (`Resources.loadTileMapData`), so its layers are ready
	in `enter`.

	A runner, a sprite of an image created in code, is placed at the start object and walks to and fro in fixed steps, turning back 20 pixels from
	the start or at a cell whose tile's `solid` property is true. The camera is placed on the runner, follows it with a dead zone it stays within, and is
	confined to the map's edges by its bounds. The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60`
	in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: a Tiled map", designWidth: 400, designHeight: 300}).run(new MapScene());
	}
}

/** The scene: the map, the runner and the camera following it. */
class MapScene extends Scene {
	// The runner's speed, in the map's pixels a second.
	static inline final SPEED = 24.;

	final world = new SceneLayer2d();
	var map:TileMap2d;
	var walls:TileLayer2d;
	var runner:Sprite2d;
	var direction = 1.;
	var startX = 0.;
	var printed = false;
	var frames = 0;

	/** Creates the scene, its background the map's edge, dark. */
	public function new() {
		super();
		background = 0xff10141c;
	}

	override public function preload(resources:helix.gyre.Resources):Void
		resources.loadTileMapData("level.tmj");

	override public function enter():Void {
		var resources = application.resources;
		addSceneLayer(world);
		map = world.root.add(new TileMap2d(resources.loadTileMapData("level.tmj")));
		walls = map.findTileLayer("walls");
		var start = map.findObjectLayer("spawns").findObject("start");
		runner = world.root.add(new Sprite2d(resources.createImageData(ImageData.filled(10, 14, 0xffe63946))));
		runner.anchorY = 1;
		startX = start.x;
		runner.transform.position.set(start.x, start.y);
		var camera = world.camera;
		camera.transform.position.set(start.x, start.y);
		camera.setDeadZone(80, 60);
		camera.setBounds(0, 0, 40 * map.tileWidth, 24 * map.tileHeight);
		camera.follow(runner, 0, 0);
	}

	override public function fixedUpdate(step:Float):Void {
		var position = runner.transform.position;
		var ahead = position.x + direction * (SPEED * step + 6);
		// A cell whose tile is solid turns the runner back, as a wall would.
		var tile = walls.getTile(walls.getColumnAt(ahead), walls.getRowAt(position.y - 1));
		if (tile != null && tile.properties.getBool("solid") || Math.abs(ahead - startX) > 20)
			direction = -direction;
		position.x += direction * SPEED * step;
	}

	override public function update(delta:Float):Void {
		if (!printed) {
			printed = true;
			var chest = map.findObjectLayer("spawns").findObject("chest");
			trace('the tile map: ${map.layers.length} layers, the runner at the start object, a ${chest.className} at ${chest.x}, ${chest.y}');
		}
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
