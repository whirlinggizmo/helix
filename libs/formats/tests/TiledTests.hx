import haxe.io.Bytes;
import haxe.io.BytesOutput;
import helix.formats.deflate.Deflate;
import helix.formats.tiled.TiledMap;
import helix.formats.tiled.TiledTileset;

/** Checks Tiled's reader with the library alone, on maps and tilesets written here: a map's fields and properties of every type, a
	tileset embedded and one in a `.tsj` file of its own (listed, then set), a collection of images, margins and spacing, tiles' classes,
	properties, animations and collision shapes; tile layers as an array, base64, zlib and gzip, their flip bits past 2^31, an infinite
	map's chunks at negative places; objects of every shape, a tile object flipped, a text and a template; an image layer, a group and
	their offsets, parallax, tint, opacity and visibility; the other orientations' fields; the tilesets and tiles a global id names; and
	what throws. */
class TiledTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-9;

	// The String a call throws, or null when it doesn't.
	static function thrown(call:Void->Void):Null<String> {
		try
			call()
		catch (e:String)
			return e;
		return null;
	}

	// Cells as little-endian 32-bit ids.
	static function raw(cells:Array<Int>):Bytes {
		var out = new BytesOutput();
		for (c in cells)
			out.writeInt32(c);
		return out.getBytes();
	}

	// Bytes as a zlib stream: its header, the DEFLATE stream and its Adler-32, big-endian.
	static function zlib(data:Bytes):Bytes {
		var out = new BytesOutput();
		out.bigEndian = true;
		out.writeByte(0x78);
		out.writeByte(0x9c);
		out.write(Deflate.compress(data, 8));
		out.writeInt32(haxe.crypto.Adler32.make(data));
		return out.getBytes();
	}

	// Bytes as a gzip member: its header (a file name, as gzip's tool writes one), the DEFLATE stream, its CRC-32 and its length.
	static function gzip(data:Bytes):Bytes {
		var out = new BytesOutput();
		for (b in [0x1f, 0x8b, 8, 8, 0, 0, 0, 0, 0, 3])
			out.writeByte(b);
		out.writeString("cells.bin");
		out.writeByte(0);
		out.write(Deflate.compress(data, 8));
		out.writeInt32(haxe.crypto.Crc32.make(data));
		out.writeInt32(data.length);
		return out.getBytes();
	}

	static function base64(bytes:Bytes):String
		return haxe.crypto.Base64.encode(bytes);

	// The cells every tile layer of the first map has, a 4 by 3 grid.
	static final CELLS = [1, 2, 0, 0, 0, 1, 1, 0, 9, 0, 0, 1];

	// A tile layer of the first map, its data in an encoding.
	static function tileLayer(name:String, encoding:String):String {
		var data = switch encoding {
			case "csv": '"data": ${haxe.Json.stringify(CELLS)}';
			case "base64": '"encoding": "base64", "data": "${base64(raw(CELLS))}"';
			case "zlib": '"encoding": "base64", "compression": "zlib", "data": "${base64(zlib(raw(CELLS)))}"';
			case _: '"encoding": "base64", "compression": "gzip", "data": "${base64(gzip(raw(CELLS)))}"';
		}
		return '{"type": "tilelayer", "id": 1, "name": "$name", "width": 4, "height": 3, "x": 0, "y": 0, "opacity": 1, "visible": true, $data}';
	}

	// The first map: an embedded tileset of an image, a tileset in a file of its own, and every kind of layer.
	static function map():String {
		return '{
			"type": "map", "version": "1.10", "tiledversion": "1.11.0", "orientation": "orthogonal", "renderorder": "left-up",
			"width": 4, "height": 3, "tilewidth": 16, "tileheight": 16, "infinite": false, "backgroundcolor": "#203040",
			"class": "Level", "parallaxoriginx": 32, "parallaxoriginy": 8, "nextlayerid": 9, "nextobjectid": 9,
			"properties": [
				{"name": "title", "type": "string", "value": "Caves"},
				{"name": "gravity", "type": "float", "value": 9.5},
				{"name": "lives", "type": "int", "value": 3},
				{"name": "dark", "type": "bool", "value": true},
				{"name": "fog", "type": "color", "value": "#80ff0000"},
				{"name": "sky", "type": "color", "value": "#102030"},
				{"name": "unset", "type": "color", "value": ""},
				{"name": "music", "type": "file", "value": "../music/caves.ogg"},
				{"name": "boss", "type": "object", "value": 7},
				{"name": "mood", "type": "string", "propertytype": "Mood", "value": "grim"},
				{"name": "spawn", "type": "class", "propertytype": "Spawn", "value": {"count": 4, "kind": "bat", "boss": false, "at": {"x": 1}}}
			],
			"tilesets": [
				{"firstgid": 1, "name": "cave", "class": "Rock", "image": "../images/cave.png", "imagewidth": 70, "imageheight": 52,
				 "tilewidth": 16, "tileheight": 16, "tilecount": 8, "columns": 4, "margin": 1, "spacing": 2,
				 "tileoffset": {"x": 2, "y": -3}, "objectalignment": "bottom", "transparentcolor": "#ff00ff",
				 "properties": [{"name": "solid", "type": "bool", "value": true}],
				 "tiles": [
					{"id": 0, "type": "Wall", "probability": 0.5, "properties": [{"name": "hits", "type": "int", "value": 2}],
					 "objectgroup": {"type": "objectgroup", "draworder": "index", "objects": [{"id": 1, "x": 0, "y": 8, "width": 16, "height": 8}]}},
					{"id": 5, "class": "Water", "animation": [{"tileid": 5, "duration": 100}, {"tileid": 6, "duration": 250}]}
				 ]},
				{"firstgid": 9, "source": "props.tsj"}
			],
			"layers": [
				${tileLayer("csv", "csv")},
				${tileLayer("plain", "base64")},
				${tileLayer("zlib", "zlib")},
				${tileLayer("gzip", "gzip")},
				{"type": "tilelayer", "id": 5, "name": "flipped", "width": 4, "height": 1, "data": [2147483649, 1073741826, 536870913, 3758096385],
				 "offsetx": 4, "offsety": -2, "opacity": 0.5, "parallaxx": 0.5, "parallaxy": 0.25, "tintcolor": "#80ff8000"},
				{"type": "objectgroup", "id": 6, "name": "things", "draworder": "index", "class": "Spawns", "objects": [
					{"id": 1, "name": "start", "point": true, "x": 24, "y": 40},
					{"id": 2, "name": "door", "class": "Exit", "x": 48, "y": 0, "width": 16, "height": 32, "rotation": 90, "visible": false,
					 "properties": [{"name": "to", "type": "string", "value": "level2"}]},
					{"id": 3, "name": "path", "x": 2, "y": 3, "width": 0, "height": 0, "polyline": [{"x": 0, "y": 0}, {"x": 10, "y": 5}]},
					{"id": 4, "name": "pool", "x": 0, "y": 0, "polygon": [{"x": 0, "y": 0}, {"x": 8, "y": 0}, {"x": 4, "y": 6}]},
					{"id": 5, "name": "coin", "type": "Coin", "gid": 2147483657, "x": 32, "y": 48, "width": 32, "height": 16},
					{"id": 6, "name": "pond", "ellipse": true, "x": 0, "y": 0, "width": 8, "height": 4},
					{"id": 7, "name": "sign", "x": 8, "y": 8, "width": 40, "height": 20,
					 "text": {"text": "Danger", "fontfamily": "Serif", "pixelsize": 12, "wrap": true, "color": "#ff102030", "bold": true,
					          "italic": true, "underline": true, "strikeout": true, "kerning": false, "halign": "center", "valign": "bottom"}},
					{"id": 8, "template": "bat.tj", "x": 1, "y": 2}
				]},
				{"type": "group", "id": 7, "name": "sky", "offsetx": 10, "parallaxx": 0.5, "opacity": 0.75, "tintcolor": "#ff00ff00", "layers": [
					{"type": "imagelayer", "id": 8, "name": "clouds", "image": "clouds.png", "imagewidth": 64, "imageheight": 32,
					 "repeatx": true, "visible": false, "transparentcolor": "#000000"}
				]}
			]
		}';
	}

	// The first map's tileset in a file of its own: a collection of two images, one of them a part of its image.
	static function props():String {
		return '{"type": "tileset", "name": "props", "tilewidth": 32, "tileheight": 48, "tilecount": 2, "columns": 0, "margin": 0, "spacing": 0,
			"tiles": [
				{"id": 0, "image": "props/barrel.png", "imagewidth": 24, "imageheight": 30},
				{"id": 4, "image": "props/sheet.png", "imagewidth": 64, "imageheight": 64, "x": 32, "y": 16, "width": 32, "height": 48,
				 "properties": [{"name": "sprite", "type": "file", "value": "barrel.json"}]}
			]}';
	}

	static function main():Void {
		fields();
		tilesets();
		layers();
		objects();
		infinite();
		orientations();
		refused();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}

	// The first map, its tileset in a file of its own set.
	static function first():TiledMap {
		var map = TiledMap.read(map(), "levels/caves.tmj");
		map.setTileset(map.missingTilesets[0].tilesetIndex, props());
		return map;
	}

	static function fields():Void {
		var map = first();
		check(map.path == "levels/caves.tmj" && map.orientation == "orthogonal" && map.renderOrder == "left-up" && !map.infinite,
			"the map's path, orientation, render order");
		check(map.columnCount == 4 && map.rowCount == 3 && map.tileWidth == 16 && map.tileHeight == 16, "the map's grid and cells");
		check(map.backgroundColor == 0xff203040 && map.className == "Level" && map.parallaxOriginX == 32 && map.parallaxOriginY == 8,
			"its background opaque, its class, its parallax origin");
		var p = map.properties;
		check(p.names.join(",") == "title,gravity,lives,dark,fog,sky,unset,music,boss,mood,spawn", "the properties' names in the file's order");
		check(p.getString("title") == "Caves" && near(p.getFloat("gravity"), 9.5) && p.getInt("lives") == 3 && p.getBool("dark"),
			"string, float, int and bool properties");
		check(p.getColor("fog") == 0x80ff0000 && p.getColor("sky") == 0xff102030 && p.getColor("unset", 5) == 5,
			"colors as 0xAARRGGBB, #RRGGBB opaque, an empty color the fallback");
		check(p.getString("music") == "levels/../music/caves.ogg"
			&& p.getType("music") == "file", "a file resolved against the map's directory");
		check(p.getInt("boss") == 7 && p.getType("boss") == "object", "an object's id");
		check(p.getString("mood") == "grim" && p.getPropertyType("mood") == "Mood" && p.getPropertyType("title") == "", "an enum's custom type");
		var spawn = p.getMembers("spawn");
		check(p.getType("spawn") == "class" && p.getPropertyType("spawn") == "Spawn" && spawn != null, "a class property's members");
		check(spawn.getInt("count") == 4
			&& spawn.getString("kind") == "bat"
			&& !spawn.getBool("boss", true)
			&& spawn.getMembers("at").getFloat("x") == 1,
			"members typed by their JSON values, nested");
		check(!p.hasProperty("missing")
			&& p.getType("missing") == ""
			&& p.getInt("missing", 7) == 7
			&& p.getMembers("missing") == null,
			"a missing property returns the fallback");
		check(p.getBool("lives", true) && p.getInt("dark") == 1 && p.getString("lives") == "3" && p.getInt("gravity") == 9 && p.getFloat("title", 2) == 2,
			"another type's value converted, or the fallback");
	}

	static function tilesets():Void {
		var map = TiledMap.read(map(), "levels/caves.tmj");
		var missing = map.missingTilesets;
		check(missing.length == 1 && missing[0].tilesetIndex == 1 && missing[0].path == "levels/props.tsj", "a tileset in a file of its own listed");
		check(thrown(() -> map.tilesets) == "levels/caves.tmj: tileset levels/props.tsj is missing", "tilesets throws while one is missing");
		check(map.findTileset(1) == 0 && map.findTileset(9) == -1, "a missing tileset's ids aren't found");
		check(thrown(() -> map.setTileset(0, props())) != null && thrown(() -> map.setTileset(2, props())) != null,
			"an embedded tileset or an index out of range isn't set");
		check(thrown(() -> map.setTileset(1, "{")) != null
			&& map.missingTilesets.length == 1, "a broken tileset throws and remains missing");
		map.setTileset(1, props());
		check(map.missingTilesets.length == 0 && map.tilesets.length == 2, "set, the tilesets read");
		var cave = map.tilesets[0], kit = map.tilesets[1];
		check(cave.name == "cave" && cave.className == "Rock" && cave.path == "" && cave.firstGlobalId == 1, "an embedded tileset");
		check(cave.imagePath == "levels/../images/cave.png"
			&& cave.imageWidth == 70
			&& cave.imageHeight == 52, "its image beside the map");
		check(cave.tileCount == 8 && cave.columnCount == 4 && cave.margin == 1 && cave.spacing == 2 && cave.tileOffsetX == 2 && cave.tileOffsetY == -3,
			"its grid, margin, spacing and drawing offset");
		check(cave.transparentColor == 0xffff00ff && cave.objectAlignment == "bottom" && cave.tileRenderSize == "tile" && cave.fillMode == "stretch",
			"its transparent color, alignment, render size and fill mode");
		check(cave.getTileX(5) == 1 + 1 * 18 && cave.getTileY(5) == 1 + 1 * 18 && cave.getTileX(3) == 1
			+ 3 * 18, "a tile's place past the margin and spacing");
		check(cave.properties.getBool("solid"), "the tileset's properties");
		var wall = cave.findTile(0), water = cave.findTile(5);
		check(wall.className == "Wall" && wall.probability == 0.5 && wall.properties.getInt("hits") == 2 && wall.frames.length == 0,
			"a tile's class from its type, probability, properties");
		check(wall.objects.length == 1 && wall.objects[0].y == 8 && wall.objects[0].height == 8, "a tile's collision shapes");
		check(wall.imagePath == "" && wall.x == 1 && wall.y == 1 && wall.width == 16 && wall.height == 16, "a tile's rectangle in the tileset's image");
		check(water.className == "Water"
			&& water.frames.length == 2
			&& water.frames[1].tileId == 6
			&& near(water.frames[1].duration, .25),
			"an animation's frames, in seconds");
		check(cave.findTile(1) == null && water.probability == 1, "a tile the tileset doesn't list");
		check(kit.path == "levels/props.tsj" && kit.firstGlobalId == 9 && kit.imagePath == "" && kit.columnCount == 0, "a collection of images");
		var barrel = kit.findTile(0), crate = kit.findTile(4);
		check(barrel.imagePath == "levels/props/barrel.png" && barrel.width == 24 && barrel.height == 30 && barrel.x == 0,
			"a tile's own image beside its tileset, its whole image");
		check(crate.imagePath == "levels/props/sheet.png" && crate.x == 32 && crate.y == 16 && crate.width == 32 && crate.height == 48,
			"a part of a tile's image");
		check(crate.properties.getString("sprite") == "levels/barrel.json", "a file property beside its tileset's file");
		check(map.findTileset(1) == 0 && map.findTileset(8) == 0 && map.findTileset(9) == 1 && map.findTileset(13) == 1, "a global id's tileset");
		check(map.findTileset(0) == -1 && map.findTileset(10) == -1 && map.findTileset(99) == -1, "0 and ids outside every tileset");
		check(map.findTileset(1 | TiledMap.FLIPPED_HORIZONTALLY | TiledMap.FLIPPED_DIAGONALLY) == 0, "the flip bits ignored");
		check(map.findTile(6) == water && map.findTile(13) == crate && map.findTile(2) == null, "a global id's tile");
		var alone = TiledTileset.read(props(), "kits/props.tsj", 100);
		check(alone.firstGlobalId == 100
			&& alone.hasGlobalId(104)
			&& !alone.hasGlobalId(101)
			&& alone.findTile(0).imagePath == "kits/props/barrel.png",
			"a .tsj read alone");
	}

	static function layers():Void {
		var map = first();
		check(map.layers.length == 7, "every layer at the top");
		for (name in ["csv", "plain", "zlib", "gzip"]) {
			var layer = map.findLayer(name);
			check(layer.kind == Tiles
				&& layer.columnCount == 4
				&& layer.rowCount == 3
				&& layer.cells.join(",") == CELLS.join(","), 'the $name layer\'s cells');
		}
		var csv = map.findLayer("csv");
		check(csv.getCell(0, 2) == 9 && csv.getCell(3, 2) == 1 && csv.getCell(4, 0) == 0 && csv.getCell(-1, 0) == 0, "a cell by column and row");
		check(csv.firstColumn == 0 && csv.firstRow == 0 && csv.objects.length == 0 && csv.imagePath == "", "a tile layer's other kinds' fields");
		var flipped = map.findLayer("flipped");
		check(flipped.cells[0] == (1 | TiledMap.FLIPPED_HORIZONTALLY) && flipped.cells[0] < 0, "an id past 2^31 its 32 bits");
		check(flipped.cells[1] == (2 | TiledMap.FLIPPED_VERTICALLY) && flipped.cells[2] == (1 | TiledMap.FLIPPED_DIAGONALLY),
			"the vertical and the diagonal flip");
		check(flipped.cells[3] & TiledMap.ID_MASK == 1 && flipped.cells[3] == (1 | 0xe0000000), "every flip at once");
		check(flipped.offsetX == 4 && flipped.offsetY == -2 && flipped.opacity == .5 && flipped.parallaxX == .5 && flipped.parallaxY == .25,
			"a layer's offset, opacity and parallax");
		check(flipped.tint == 0x80ff8000 && csv.tint == 0xffffffff && csv.parallaxX == 1 && csv.visible, "a tint, and the defaults");
		var things = map.findLayer("things");
		check(things.kind == Objects && things.drawOrder == "index" && things.className == "Spawns" && things.objects.length == 8, "an object layer");
		var sky = map.findLayer("sky"), clouds = map.findLayer("clouds");
		check(sky.kind == Group && sky.layers.length == 1 && sky.layers[0] == clouds && sky.offsetX == 10 && sky.opacity == .75,
			"a group, its layers found within it");
		check(clouds.kind == Image && clouds.imagePath == "levels/clouds.png" && clouds.imageWidth == 64 && clouds.imageHeight == 32,
			"an image layer's image beside the map");
		check(clouds.repeatX && !clouds.repeatY && !clouds.visible && clouds.transparentColor == 0xff000000, "its repeat, visibility, transparent color");
		check(map.findLayer("none") == null, "a layer not there");
	}

	static function objects():Void {
		var list = first().findLayer("things").objects;
		var start = list[0], door = list[1], path = list[2], pool = list[3], coin = list[4], pond = list[5], sign = list[6], bat = list[7];
		check(start.kind == Point && start.x == 24 && start.y == 40 && start.width == 0 && start.name == "start" && start.id == 1, "a point");
		check(door.kind == Rectangle
			&& door.className == "Exit"
			&& near(door.rotation, Math.PI / 2)
			&& !door.visible
			&& door.width == 16
			&& door.properties.getString("to") == "level2",
			"a rectangle: its class, rotation in radians, visibility and properties");
		check(path.kind == Polyline && path.points.join(",") == "0,0,10,5" && path.x == 2 && path.y == 3, "a polyline");
		check(pool.kind == Polygon && pool.points.join(",") == "0,0,8,0,4,6", "a polygon");
		check(coin.kind == Tile
			&& coin.className == "Coin"
			&& coin.globalId == (9 | TiledMap.FLIPPED_HORIZONTALLY)
			&& coin.width == 32,
			"a tile object flipped, its class from its type");
		check(pond.kind == Ellipse && pond.width == 8 && pond.height == 4, "an ellipse");
		check(sign.kind == Text && sign.text == "Danger" && sign.fontFamily == "Serif" && sign.pixelSize == 12 && sign.wrap && sign.color == 0xff102030,
			"a text and its font");
		check(sign.bold
			&& sign.italic
			&& sign.underline
			&& sign.strikeOut
			&& !sign.kerning
			&& sign.horizontalAlignment == "center"
			&& sign.verticalAlignment == "bottom",
			"a text's style and alignment");
		check(door.text == "" && door.pixelSize == 16 && door.kerning && door.horizontalAlignment == "left" && door.globalId == 0,
			"another shape's text fields their defaults");
		check(bat.templatePath == "levels/bat.tj" && bat.kind == Rectangle && bat.x == 1 && door.templatePath == "", "a template's path");
	}

	static function infinite():Void {
		var low = [5, 0, 0, 6], high = [7, 8, 0, 0];
		var text = '{"type": "map", "orientation": "orthogonal", "width": 4, "height": 4, "tilewidth": 8, "tileheight": 8, "infinite": true,
			"tilesets": [{"firstgid": 1, "name": "t", "image": "t.png", "tilewidth": 8, "tileheight": 8, "tilecount": 8, "columns": 8}],
			"layers": [
				{"type": "tilelayer", "name": "csv", "startx": -2, "starty": -2, "width": 4, "height": 4, "chunks": [
					{"x": -2, "y": -2, "width": 2, "height": 2, "data": $low},
					{"x": 0, "y": 2, "width": 2, "height": 2, "data": $high}]},
				{"type": "tilelayer", "name": "zlib", "encoding": "base64", "compression": "zlib", "chunks": [
					{"x": -2, "y": -2, "width": 2, "height": 2, "data": "${base64(zlib(raw(low)))}"},
					{"x": 0, "y": 2, "width": 2, "height": 2, "data": "${base64(zlib(raw(high)))}"}]},
				{"type": "tilelayer", "name": "empty", "chunks": []}
			]}';
		var map = TiledMap.read(text, "endless.tmj");
		check(map.infinite && map.tilesets.length == 1, "an infinite map");
		for (name in ["csv", "zlib"]) {
			var layer = map.findLayer(name);
			check(layer.firstColumn == -2 && layer.firstRow == -2 && layer.columnCount == 4 && layer.rowCount == 6, '$name: its chunks\' union');
			check(layer.getCell(-2, -2) == 5 && layer.getCell(-1, -1) == 6 && layer.getCell(0, 2) == 7 && layer.getCell(1, 2) == 8,
				'$name: its chunks\' cells by column and row');
			check(layer.getCell(0, 0) == 0 && layer.getCell(-3, -2) == 0 && layer.cells.length == 24, '$name: the gaps between them empty');
		}
		var empty = map.findLayer("empty");
		check(empty.columnCount == 0 && empty.rowCount == 0 && empty.cells.length == 0, "a layer without chunks");
	}

	static function orientations():Void {
		function oriented(fields:String):TiledMap
			return TiledMap.read('{"type": "map", "width": 2, "height": 2, "tilewidth": 32, "tileheight": 16, $fields, "layers": []}', "o.tmj");
		check(oriented('"orientation": "isometric"').orientation == "isometric", "an isometric map");
		var staggered = oriented('"orientation": "staggered", "staggeraxis": "y", "staggerindex": "odd"');
		check(staggered.orientation == "staggered" && staggered.staggerAxis == "y" && staggered.staggerIndex == "odd", "a staggered map");
		var hexagonal = oriented('"orientation": "hexagonal", "hexsidelength": 12, "staggeraxis": "x", "staggerindex": "even"');
		check(hexagonal.hexSideLength == 12 && hexagonal.staggerAxis == "x" && hexagonal.staggerIndex == "even", "a hexagonal map");
		var plain = oriented('"version": "1.10"');
		check(plain.orientation == "orthogonal" && plain.renderOrder == "right-down" && plain.backgroundColor == 0 && plain.tilesets.length == 0,
			"the defaults");
	}

	static function refused():Void {
		function map(layer:String, ?tilesets:String):String
			return '{"type": "map", "width": 2, "height": 2, "tilewidth": 8, "tileheight": 8, "tilesets": ${tilesets == null ? "[]" : tilesets},
				"layers": [$layer]}';
		function reads(text:String):Null<String>
			return thrown(() -> TiledMap.read(text, "bad.tmj"));
		var cells = [1, 2, 3, 4];
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "data": [1, 2, 3, 4]}')) == null, "a valid map reads");
		check(reads("{") != null && reads("[]") != null && reads("") != null, "text that isn't a JSON object throws");
		check(StringTools.startsWith(reads('{"type": "tileset", "width": 1}'), "bad.tmj"), "a tileset read as a map throws, naming the file");
		check(reads('{"type": "map", "height": 2, "tilewidth": 8, "tileheight": 8}') != null, "a map without its width throws");
		check(reads('{"type": "map", "width": "2", "height": 2, "tilewidth": 8, "tileheight": 8}') != null, "a field of another kind throws");
		check(reads('{"type": "map", "width": 2, "height": 2, "tilewidth": 0, "tileheight": 8}') != null, "a cell 0 pixels wide throws");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "data": [1, 2, 3]}')).indexOf("layer a") >= 0,
			"too few cells throw, naming the layer");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "data": [1, 2, 3, -4]}')) != null, "a negative id throws");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "base64", "data": "${base64(raw([1, 2, 3]))}"}')) != null,
			"too few base64 cells throw");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "base64", "compression": "zlib", "data": "${base64(zlib(raw([1, 2, 3, 4, 5])))}"}')) != null,
			"too many zlib cells throw");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "base64", "compression": "zlib", "data": "${base64(raw(cells))}"}')) != null,
			"zlib data that isn't zlib throws");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "base64", "compression": "gzip", "data": "${base64(zlib(raw(cells)))}"}')) != null,
			"gzip data that isn't gzip throws");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "base64", "compression": "zstd", "data": "KLUv/QBYAAA="}'))
			.indexOf("Zstandard") >= 0,
			"Zstandard throws, naming it");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "base64", "compression": "lz4", "data": ""}')) != null,
			"another compression throws");
		check(reads(map('{"type": "tilelayer", "name": "a", "width": 2, "height": 2, "encoding": "xml", "data": ""}')) != null, "another encoding throws");
		check(reads(map('{"type": "spritelayer", "name": "a"}')) != null, "another kind of layer throws");
		check(reads(map('{"type": "objectgroup", "name": "a", "objects": [{"id": 1, "x": "left"}]}')).indexOf("object 0") >= 0,
			"a broken object throws, naming it");
		check(reads(map('{"type": "objectgroup", "name": "a", "objects": [], "properties": [{"name": "p", "type": "vector", "value": 1}]}')) != null,
			"a property of another type throws");
		check(reads(map("", '[{"firstgid": 1, "source": "tiles.tsx"}]')).indexOf(".tsj") >= 0, "a tileset in Tiled's XML throws");
		check(reads(map("", '[{"firstgid": 0, "name": "t", "image": "t.png", "tilewidth": 8, "tileheight": 8, "tilecount": 1, "columns": 1}]')) != null,
			"a first id of 0 throws");
		check(reads(map("", '[{"firstgid": 1, "name": "t", "tilewidth": 8, "tileheight": 8, "tilecount": 1, "tiles": [{"id": 0}]}]')) != null,
			"a collection's tile without an image throws");
		check(reads(map("",
			'[{"firstgid": 1, "name": "t", "image": "t.png", "tilewidth": 8, "tileheight": 8, "tilecount": 1, "columns": 1, "tiles": [{"id": 0}, {"id": 0}]}]')) != null,
			"a tile listed twice throws");
		check(reads(map("",
			'[{"firstgid": 1, "name": "t", "image": "t.png", "tilewidth": 8, "tileheight": 8, "tilecount": 1, "columns": 1, "transparentcolor": "pink"}]')) != null,
			"a color that isn't one throws");
		check(thrown(() -> TiledTileset.read('{"type": "map"}', "x.tsj", 1)) != null, "a map read as a tileset throws");
	}
}
