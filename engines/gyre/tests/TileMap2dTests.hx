import haxe.io.Bytes;
import helix.formats.tiled.TiledMap;
import helix.gyre.Application;
import helix.gyre.ImageLayer2d;
import helix.gyre.Node2d;
import helix.gyre.ObjectLayer2d;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.Scene;
import helix.gyre.TileLayer2d;
import helix.gyre.TileMap2d;
import helix.gyre.TileMapParts;
import helix.log.Log;
import helix.log.LogLevel;
import helix.math.Vector2;
import helix.services.tilemaps.TileMapData;
import SceneLayer2dTests.Scene2d;

/** Checks Gyre's `TileMap2d` (SCENE2D.md step 8) over the renderer tests' fakes and their stand-in GPU that draws quads into pixels
	(`PixelGraphics`): a map loaded in a scene's preload with its tilesets and images, a node for each of its layers, groups' offsets,
	opacity, visibility and tints passed down; tiles placed in their cells, flipped horizontally, vertically and across their diagonal
	as Tiled draws them, a tile larger than its cell and a tileset's offset, an animated tile on the scene's clock and paused with it;
	the tiles of one image one draw, two images two, and the cells outside the view not written, a large map's quads those its view
	displays; cells read and set, refused outside the layer and for an id outside the tilesets, the cell at a place and a cell's middle; a
	tint, the opacity down the tree and a parallax; an object layer's objects read and its tile object drawn; an image layer repeated
	across the view; `SceneLayer2d.pick` and `computeBounds` over a map; a map loading, failed, its image failed, a map that isn't
	orthogonal, a map and its tileset's image loaded again, a lost context, and the uses ended with the map. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class TileMap2dTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static inline final BACKGROUND = 0xff202020;
	static inline final RED = 0xffff0000;
	static inline final BLUE = 0xff0000ff;
	static inline final GREEN = 0xff00ff00;
	static inline final WHITE = 0xffffffff;

	static function frame(seconds = 1 / 60):Void
		SceneLayer2dTests.frame(seconds);

	static function drawn(seconds = 1 / 60):Void
		SceneLayer2dTests.drawn(seconds);

	static function at(x:Float, y:Float):Int
		return SceneLayer2dTests.at(x, y);

	// The warnings logged while code runs.
	static function warningsOf(code:Void->Void):Array<String> {
		var lines = [];
		var listener = (level:LogLevel, line:String) -> if (level == LogLevel.Warning) lines.push(line);
		Log.listen(listener);
		code();
		Log.unlisten(listener);
		return lines;
	}

	// The draws of this frame that drew a quad.
	static function drawCount():Int {
		var counted = [];
		for (q in SceneLayer2dTests.quads())
			if (counted.indexOf(q.draw) < 0)
				counted.push(q.draw);
		return counted.length;
	}

	// A map of cells 10 by 10 pixels: its tilesets, its layers and its other fields.
	static function map(columns:Int, rows:Int, tilesets:String, layers:String, ?fields:String):String
		return '{"type": "map", "orientation": "orthogonal", "width": $columns, "height": $rows, "tilewidth": 10, "tileheight": 10,
			${fields == null ? "" : fields + ","} "tilesets": $tilesets, "layers": $layers}';

	static function tiles(name:String, columns:Int, rows:Int, cells:Array<Int>, ?fields:String):String
		return '{"type": "tilelayer", "name": "$name", "width": $columns, "height": $rows, ${fields == null ? "" : fields + ","} "data": ${ids(cells)}}';

	// Global ids as Tiled writes them: unsigned, the flip bits past 2^31 included.
	static function ids(cells:Array<Int>):String
		return "[" + [for (c in cells) c < 0 ? Std.string((c >>> 1) * 2. + (c & 1)) : Std.string(c)].join(",") + "]";

	// The tilesets: two tiles of 10 by 10 in strips.png, red and blue halves then green and white, the second animated through the
	// first; plain.png's tile, white, in a file of its own beside the map; and a tall tile of 10 by 20, green, offset.
	static final TILESETS = '[
		{"firstgid": 1, "name": "strips", "image": "strips.png", "imagewidth": 20, "imageheight": 10, "tilewidth": 10, "tileheight": 10,
		 "tilecount": 2, "columns": 2, "tiles": [{"id": 1, "type": "Water", "animation": [{"tileid": 1, "duration": 500}, {"tileid": 0, "duration": 500}]}]},
		{"firstgid": 3, "source": "plain.tsj"}
	]';

	static final PLAIN = '{"type": "tileset", "name": "plain", "image": "plain.png", "imagewidth": 10, "imageheight": 10, "tilewidth": 10,
		"tileheight": 10, "tilecount": 1, "columns": 1}';

	static final TALL = '{"firstgid": 4, "name": "tall", "image": "tall.png", "tilewidth": 10, "tileheight": 20, "tilecount": 1, "columns": 1,
		"tileoffset": {"x": 5, "y": 0}}';

	// The flips of tile 1 (red then blue across), each beside the next: without a flip, horizontal, vertical, diagonal, diagonal and vertical.
	static final FLIPS = [
		1,
		1 | TiledMap.FLIPPED_HORIZONTALLY,
		1 | TiledMap.FLIPPED_VERTICALLY,
		1 | TiledMap.FLIPPED_DIAGONALLY,
		1 | TiledMap.FLIPPED_DIAGONALLY | TiledMap.FLIPPED_VERTICALLY
	];

	// The main map: 10 by 8 cells, a tile layer of flips and the other tiles, a group of an offset layer, an object layer and an image
	// layer.
	static function level():String {
		var ground = [for (_ in 0...80) 0];
		for (i in 0...5)
			ground[i] = FLIPS[i];
		ground[10] = 2; // row 1, column 0: animated
		ground[11] = 3; // row 1, column 1: the plain tile, white
		var back = [for (_ in 0...80) 0];
		back[2 * 10 + 0] = 3;
		return map(10, 8, TILESETS, '[
			${tiles("ground", 10, 8, ground)},
			{"type": "group", "name": "back", "offsetx": 0, "offsety": 0, "opacity": 0.5, "tintcolor": "#ff00ff00", "layers": [
				${tiles("faded", 10, 8, back, '"offsetx": 10')}
			]},
			{"type": "objectgroup", "name": "things", "objects": [
				{"id": 1, "name": "start", "point": true, "x": 55, "y": 35, "properties": [{"name": "facing", "type": "string", "value": "left"}]},
				{"id": 2, "name": "crate", "gid": 3, "x": 60, "y": 70, "width": 20, "height": 10}
			]},
			{"type": "imagelayer", "name": "sky", "image": "sky.png", "visible": false, "repeatx": true}
		]', '"backgroundcolor": "#000000"');
	}

	static function files():Map<String, String> {
		return [
			"maps/level.tmj" => level(),
			"maps/plain.tsj" => PLAIN,
			"maps/strips.png" => "20x10 ffff0000 ff0000ff ff00ff00 ffffffff",
			"maps/plain.png" => "10x10 ffffffff",
			"maps/tall.png" => "10x20 ff00ff00",
			"maps/sky.png" => "10x5 ff0000ff",
			"maps/tall.tmj" => map(4, 4, '[$TALL]', '[${tiles("tall", 4, 4, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0, 0])}]', '"renderorder": "right-up"'),
			"maps/large.tmj" => map(500, 500, TILESETS, '[${tiles("all", 500, 500, [for (_ in 0...250000) 3])}]'),
			"maps/mixed.tmj" => map(4, 1, TILESETS, '[${tiles("mixed", 4, 1, [1, 3, 1, 3])}]'),
			"maps/broken.tmj" => '{"type": "map"}',
			"maps/lost.tmj" => map(2, 1, '[{"firstgid": 1, "source": "none.tsj"}]', "[]"),
			"maps/badimage.tmj" => map(2, 1,
				'[{"firstgid": 1, "name": "bad", "image": "bad.png", "tilewidth": 10, "tileheight": 10, "tilecount": 1, "columns": 1}]',
				'[${tiles("bad", 2, 1, [1, 0])}]'),
			"maps/bad.png" => "junk",
			"maps/iso.tmj" => '{"type": "map", "orientation": "isometric", "width": 2, "height": 1, "tilewidth": 10, "tileheight": 10,
				"tilesets": $TILESETS, "layers": [${tiles("iso", 2, 1, [1, 1])}]}',
			"maps/paralax.tmj" => map(10, 8, TILESETS, '[${tiles("near", 10, 8, [for (i in 0...80) i == 0 ? 3 : 0])},
				${tiles("far", 10, 8, [for (i in 0...80) i == 0 ? 3 : 0], '"parallaxx": 0, "parallaxy": 0.5, "offsety": 30')},
				{"type": "imagelayer", "name": "band", "image": "sky.png", "repeatx": true, "offsety": 60}]')
		];
	}

	// The application's scene started with the maps' files added to the fakes.
	static function start(scene:Scene):Void {
		Application.createPlatform = options -> {
			var platform = RendererTests.fakes(options);
			for (path => text in files())
				RendererTests.files.files.set(path, Bytes.ofString(text));
			return platform;
		};
		var app = SceneLayer2dTests.app = new Application({
			title: "Tiles",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		RendererTests.app = app;
		app.start(scene);
		for (_ in 0...6)
			frame(.001);
		check(app.scene == scene, "the scene is entered");
		app.steps.reset();
	}

	// A scene whose preload requests a map, and whose enter adds it to the layer.
	static function mapScene(path:String, created:TileMap2d->Void):Scene2d {
		var scene = new Scene2d();
		scene.onPreload = s -> SceneLayer2dTests.app.resources.loadTileMapData(path);
		scene.onEnter = s -> created(s.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData(path))));
		return scene;
	}

	static function linking():Void {
		check(TileMap2d.live.length == 0, "a map isn't created before the first");
		check(throws(() -> new helix.gyre.Resources(null).loadTileMapData("maps/level.png")), "another extension is refused");
	}

	static function throws(code:Void->Void):Bool {
		try
			code()
		catch (_:Dynamic)
			return true;
		return false;
	}

	static function layers():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		check(map.layers.length == 4 && map.tileWidth == 10 && map.tileHeight == 10, "a node for each layer at the top, ready in enter");
		var ground = map.findTileLayer("ground"),
			faded = map.findTileLayer("faded"),
			things = map.findObjectLayer("things"),
			sky = map.findImageLayer("sky");
		check(ground != null && faded != null && things != null && sky != null && map.findTileLayer("things") == null, "each kind found by name");
		var group = map.layers[1];
		check(group.name == "back" && group.children[0] == faded && faded.parent == group && group.opacity == .5, "a group's node and its layers");
		check(faded.transform.position.x == 10 && faded.tint == 0xff00ff00 && !sky.visible, "an offset, a group's tint passed down, a hidden layer");
		check(ground.columnCount == 10 && ground.rowCount == 8 && ground.firstColumn == 0 && ground.tiledLayer.name == "ground", "the layer's grid");
		drawn();
		// Tile 1: red on the left, blue on the right, in cells of 10 by 10 from the map's top left corner.
		check(at(2, 5) == RED && at(7, 5) == BLUE, "a tile in its cell");
		check(at(12, 5) == BLUE && at(17, 5) == RED, "flipped horizontally");
		check(at(22, 2) == RED && at(27, 7) == BLUE, "flipped vertically: unchanged across");
		check(at(32, 2) == RED && at(32, 7) == BLUE && at(37, 2) == RED, "flipped across its diagonal: red above, blue below");
		check(at(42, 2) == BLUE && at(42, 7) == RED, "flipped across its diagonal, then vertically");
		check(at(15, 15) == WHITE && at(52, 5) == BACKGROUND, "the plain tile in a file of its own; an empty cell");
		// The faded layer: plain white at column 0, row 2, moved 10 right by its offset, green by the group's tint, at half the opacity.
		var c = at(15, 25);
		check(((c >> 8) & 0xff) > 100
			&& ((c >> 8) & 0xff) < 160 && (c >> 16) & 0xff < 0x30, 'a group\'s opacity and tint: ${StringTools.hex(c)}');
		// The crate: a tile object of the plain tile, its bottom left corner at 60, 70, 20 by 10.
		check(at(62, 65) == WHITE && at(78, 65) == WHITE && at(62, 72) == BACKGROUND && at(82, 65) == BACKGROUND, "a tile object drawn at its place and size");
		check(things.findObject("start").properties.getString("facing") == "left"
			&& things.objects.length == 2
			&& things.findObject("none") == null,
			"an object layer's objects read");
		check(at(5, 72) == BACKGROUND, "a hidden image layer isn't drawn");
		check(drawCount() == 2, 'the tiles of strips.png, then those of plain.png, the faded layer\'s and the crate in the same run: ${drawCount()}');
	}

	static function cells():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		var ground = map.findTileLayer("ground");
		check(ground.getCell(1, 0) == FLIPS[1]
			&& ground.getCell(9, 7) == 0
			&& ground.getCell(10, 0) == 0
			&& ground.getCell(-1, 0) == 0,
			"a cell's global id with its flip bits; outside the layer 0");
		check(ground.getTile(0, 1).className == "Water" && ground.getTile(0, 0) == null && ground.getTile(5, 5) == null, "a cell's tile");
		check(ground.getColumnAt(25) == 2 && ground.getRowAt(-1) == -1 && ground.getRowAt(79.9) == 7, "the cell at a place");
		var middle = ground.computeCellCenter(2, 3, new Vector2());
		check(middle.x == 25 && middle.y == 35, "a cell's middle");
		check(ground.setCell(5, 0, 3), "a cell set");
		check(!ground.setCell(10, 0, 3) && !ground.setCell(0, -1, 3) && !ground.setCell(0, 0, 99),
			"refused outside the layer and for an id outside the tilesets");
		check(ground.setCell(0, 0, 0) && ground.getCell(0, 0) == 0, "a cell emptied");
		drawn();
		check(at(55, 5) == WHITE && at(2, 5) == BACKGROUND, "a cell set drawn at the next frame");
		check(map.findTileLayer("faded").getCell(0, 2) == 3 && map.dataHandle.resource.map.findLayer("ground").getCell(0, 0) == 1,
			"the layer's own copy: the map's data unchanged");
		check(ground.setCell(6, 0, 1 | TiledMap.FLIPPED_HORIZONTALLY)
			&& ground.getCell(6, 0) == (1 | TiledMap.FLIPPED_HORIZONTALLY), "a cell set flipped");
		drawn();
		check(at(62, 5) == BLUE && at(67, 5) == RED, "drawn flipped");
	}

	static function animation():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		drawn();
		check(at(2, 15) == GREEN && at(7, 15) == WHITE, "an animated tile's first frame");
		for (_ in 0...6)
			frame(.1);
		drawn();
		check(at(2, 15) == RED && at(7, 15) == BLUE, "its second frame after half a second");
		map.findTileLayer("ground").setCell(3, 1, 2);
		drawn();
		check(at(32, 15) == at(2, 15), "every cell of it in step");
		SceneLayer2dTests.app.scene.paused = true;
		var before = at(2, 15);
		for (_ in 0...6)
			frame(.1);
		drawn();
		check(at(2, 15) == before, "paused with the scene");
		map.processMode = Always;
		drawn();
		before = at(2, 15);
		// Half a second, a frame's whole time: the other frame, wherever the real clock was.
		for (_ in 0...5)
			frame(.1);
		drawn();
		check(at(2, 15) != before, "advanced under Always while the scene is paused");
	}

	static function large():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/large.tmj", m -> map = m));
		drawn();
		var quads = SceneLayer2dTests.quads().length;
		check(quads > 0 && quads <= 11 * 9 && drawCount() == 1, 'a 500 by 500 map writes the cells its view displays, in one draw: $quads quads');
		var layer = SceneLayer2dTests.app.scene.sceneLayers[0];
		var world = cast(layer, helix.gyre.SceneLayer2d);
		world.camera.transform.position.set(2500, 2500);
		drawn();
		var moved = SceneLayer2dTests.quads().length;
		check(moved > 0 && moved <= 11 * 9 && at(50, 37) == WHITE, 'the view moved to the map\'s middle: $moved quads');
		world.camera.zoom = .5;
		drawn();
		check(SceneLayer2dTests.quads().length <= 21 * 16 + 21, "zoomed out, the cells its wider view displays");
		var box = map.computeBounds();
		check(box.minX == 0 && box.minY == 0 && box.maxX == 5000 && box.maxY == 5000, "the map's bounds: every cell");
	}

	static function mixed():Void {
		start(mapScene("maps/mixed.tmj", m -> {}));
		drawn();
		check(drawCount() == 2 && SceneLayer2dTests.quads().length == 4, "two images in a layer: a draw for each, the tiles of one image together");
		check(at(2, 5) == RED && at(15, 5) == WHITE && at(22, 5) == RED && at(35, 5) == WHITE, "each tile in its cell");
	}

	static function tall():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/tall.tmj", m -> map = m));
		drawn();
		// The tall tile at column 0, row 3: its bottom on the row's bottom (40), 20 high, moved 5 right by its tileset's offset.
		check(at(7, 25) == GREEN && at(14, 38) == GREEN && at(2, 30) == BACKGROUND && at(7, 18) == BACKGROUND, "a tile larger than its cell, offset");
		var world = cast(SceneLayer2dTests.app.scene.sceneLayers[0], helix.gyre.SceneLayer2d);
		// The view moved up 45: the cell (30 to 40) draws at 75 to 85, below the view, and the tile's top half within it.
		world.camera.transform.position.set(50, 37.5 - 45);
		drawn();
		check(at(7, 70) == GREEN, "drawn while its cell is below the view and the tile reaches into it");
		world.camera.transform.position.set(50, 37.5);
		frame();
		check(world.pick(7, 25) == map.findTileLayer("tall") && world.pick(2, 30) == null,
			"SceneLayer2d.pick returns it where its tile is drawn, not its cell");
	}

	static function tintAndParallax():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/paralax.tmj", m -> map = m));
		var near = map.findTileLayer("near"), far = map.findTileLayer("far");
		check(far.parallaxX == 0 && far.parallaxY == .5 && near.parallaxX == 1, "the layers' parallax");
		near.tint = 0xffff0000;
		drawn();
		// The far layer is moved by the view's middle's distance from the parallax origin (0, 0) times 1 less its parallax: 50 across and
		// 18.75 down from its tile at 0, 30.
		check(at(5, 5) == RED && at(55, 53) == WHITE && at(5, 35) == BACKGROUND, "a tint; the far layer moved by its parallax");
		check(at(5, 62) == BLUE && at(55, 62) == BLUE && at(95, 62) == BLUE, "an image layer repeated across the view");
		var world = cast(SceneLayer2dTests.app.scene.sceneLayers[0], helix.gyre.SceneLayer2d);
		world.camera.transform.position.set(50 + 20, 37.5 + 20);
		drawn();
		check(at(55, 47) == WHITE && at(55, 53) == BACKGROUND, "the far layer stays across the view and moves half as far down");
		check(at(5, 42) == BLUE && at(95, 42) == BLUE, "the repeated image follows the camera, still across the view");
		check(world.pick(55, 47) == far, "SceneLayer2d.pick returns it where its parallax draws it");
	}

	static function picking():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		frame();
		var world = cast(SceneLayer2dTests.app.scene.sceneLayers[0], helix.gyre.SceneLayer2d);
		check(world.pick(2, 5) == map.findTileLayer("ground"), "SceneLayer2d.pick returns a filled cell's layer");
		check(world.pick(55, 45) == null, "an empty cell doesn't");
		check(world.pick(65, 65) == map.findObjectLayer("things"), "SceneLayer2d.pick returns a tile object's layer");
		map.findTileLayer("ground").pickable = false;
		check(world.pick(2, 5) == null, "a layer that isn't pickable");
		var box = map.findTileLayer("ground").computeBounds();
		check(box.minX == 0 && box.minY == 0 && box.maxX == 50 && box.maxY == 20, 'a tile layer\'s bounds: its tiles ${box.minX} ${box.maxX} ${box.maxY}');
		var all = map.computeBounds();
		check(all.maxX == 80 && all.maxY == 70, "the map's bounds: the crate's included");
	}

	static function loads():Void {
		var map:TileMap2d = null;
		var scene = new Scene2d();
		start(scene);
		RendererTests.decoder.hold = true;
		map = scene.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData("maps/level.tmj")));
		for (_ in 0...4)
			frame();
		check(map.layers.length == 0 && map.findTileLayer("ground") == null && map.tileWidth == 0 && map.computeBounds() == null,
			"a map whose images load doesn't have layers");
		RendererTests.decoder.hold = false;
		for (_ in 0...4)
			frame();
		drawn();
		check(map.layers.length == 4 && at(2, 5) == RED, "its layers created once ready, drawn");
		var failed:TileMap2d = null,
			lost:TileMap2d = null,
			iso:TileMap2d = null,
			bad:TileMap2d = null;
		var warnings = warningsOf(() -> {
			failed = scene.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData("maps/broken.tmj")));
			lost = scene.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData("maps/lost.tmj")));
			bad = scene.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData("maps/badimage.tmj")));
			iso = scene.world.root.add(new TileMap2d(SceneLayer2dTests.app.resources.loadTileMapData("maps/iso.tmj")));
			bad.transform.position.set(0, 50);
			for (_ in 0...5)
				frame();
		});
		check(failed.dataHandle.failed && failed.layers.length == 0 && lost.dataHandle.failed, "a broken map and a missing tileset fail, without layers");
		check(warnings.filter(w -> w.indexOf("maps/broken.tmj") >= 0).length == 1
			&& warnings.filter(w -> w.indexOf("none.tsj") >= 0).length == 1,
			'each failure logged: $warnings');
		check(warnings.filter(w -> w.indexOf("bad.png") >= 0).length >= 1, "an image that fails logged");
		check(warnings.filter(w -> w.indexOf("isometric") >= 0).length == 1 && iso.findTileLayer("iso").getCell(0, 0) == 1,
			"a map that isn't orthogonal logged, its cells read");
		drawn();
		check(at(5, 55) == 0xffff00ff, "a tile whose image failed drawn magenta");
	}

	static function reloads():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		var oldGround = map.findTileLayer("ground");
		oldGround.setCell(9, 7, 3);
		var replaced = level().split('"data": [1,2147483649,').join('"data": [3,3,');
		check(replaced != level(), "the changed map differs");
		RendererTests.files.files.set("maps/level.tmj", Bytes.ofString(replaced));
		SceneLayer2dTests.app.assets.notifyChanged("maps/level.tmj");
		for (_ in 0...5)
			frame();
		drawn();
		var ground = map.findTileLayer("ground");
		check(ground != oldGround && oldGround.disposed && ground.getCell(0, 0) == 3 && ground.getCell(9, 7) == 0,
			"a map loaded again creates its layers again, the cells set discarded");
		check(at(2, 5) == WHITE && at(15, 5) == WHITE, "the new cells drawn");
		RendererTests.files.files.set("maps/plain.png", Bytes.ofString("10x10 ff0000ff"));
		SceneLayer2dTests.app.assets.notifyChanged("maps/plain.png");
		for (_ in 0...5)
			frame();
		drawn();
		check(at(2, 5) == BLUE, "a tileset's image changed loads the map again");
		RendererTests.files.files.set("maps/plain.tsj",
			Bytes.ofString(PLAIN.split("plain.png").join("strips.png").split('"imagewidth": 10').join('"imagewidth": 20')));
		SceneLayer2dTests.app.assets.notifyChanged("maps/plain.tsj");
		for (_ in 0...5)
			frame();
		drawn();
		check(at(2, 5) == RED, "a tileset's file changed loads the map again");
		RendererTests.events.next.push(GraphicsRestored);
		frame();
		drawn();
		check(at(2, 5) == RED && at(42, 2) == BLUE, "drawn after a lost context");
	}

	static function disposal():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		var handle = map.dataHandle;
		var entry = ResourceTable.entryOf(handle.toInt());
		var uses = entry.uses;
		var data = handle.resource;
		var image = TileMapParts.of(data).imageHandles[0];
		map.dispose();
		check(entry.uses == uses - 1 && TileMap2d.live.indexOf(map) < 0, "a disposed map ends its data's use");
		var scene = new Scene2d();
		SceneLayer2dTests.app.changeScene(scene);
		for (_ in 0...4)
			frame();
		check(entry.released && TileMapParts.of(data) == null && ResourceTable.isReleased(image.toInt()),
			"the map's data released with its scene, and its images with it");
	}

	// The application ended with a map drawn: its data, its images and the map released.
	static function ending():Void {
		var map:TileMap2d = null;
		start(mapScene("maps/level.tmj", m -> map = m));
		drawn();
		var data = map.dataHandle.resource;
		SceneLayer2dTests.app.quit();
		frame();
		frame();
		check(SceneLayer2dTests.app.ended && TileMapParts.of(data) == null && TileMap2d.live.indexOf(map) < 0, "the application ends with a map, releasing it");
	}

	static function main():Void {
		linking();
		layers();
		cells();
		animation();
		large();
		mixed();
		tall();
		tintAndParallax();
		picking();
		loads();
		reloads();
		disposal();
		ending();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
