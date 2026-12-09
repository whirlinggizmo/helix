import haxe.io.Bytes;
import helix.log.Log;
import helix.log.LogLevel;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.images.Images;
import helix.services.tilemaps.TileMapData;
import helix.services.tilemaps.TileMaps;

/** Checks TileMaps over fakes: a Tiled map whose tilesets are embedded and in a file of its own beside it, read with its images (a
	tileset's, a collection's tiles', an image layer's in a group), each image once for each transparent color, that color's pixels rendered
	transparent; an image that won't decode null and logged; a tileset missing or broken and a map broken failing the load by name; a
	failure logged when its callback is omitted; and a load aborted. */
class TileMapsTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// The warnings logged while code runs.
	static function warningsOf(code:Void->Void):Array<String> {
		var lines = [];
		var listener = (level:LogLevel, line:String) -> if (level == LogLevel.Warning) lines.push(line);
		Log.listen(listener);
		code();
		Log.unlisten(listener);
		return lines;
	}

	static function map(tilesets:String, layers:String):String
		return '{"type": "map", "orientation": "orthogonal", "width": 2, "height": 1, "tilewidth": 8, "tileheight": 8,
			"tilesets": $tilesets, "layers": $layers}';

	static final TILESETS = '[
		{"firstgid": 1, "name": "ground", "image": "ground.png", "imagewidth": 16, "imageheight": 8, "tilewidth": 8, "tileheight": 8,
		 "tilecount": 2, "columns": 2, "transparentcolor": "#070707"},
		{"firstgid": 3, "source": "kits/props.tsj"},
		{"firstgid": 10, "name": "again", "image": "ground.png", "tilewidth": 8, "tileheight": 8, "tilecount": 2, "columns": 2}
	]';

	static final LAYERS = '[
		{"type": "tilelayer", "name": "floor", "width": 2, "height": 1, "data": [1, 3]},
		{"type": "group", "name": "back", "layers": [{"type": "imagelayer", "name": "sky", "image": "sky.png"},
			{"type": "imagelayer", "name": "broken", "image": "broken.png"}]}
	]';

	static final PROPS = '{"type": "tileset", "name": "props", "tilewidth": 8, "tileheight": 8, "tilecount": 2, "columns": 0,
		"tiles": [{"id": 0, "image": "barrel.png", "imagewidth": 2, "imageheight": 2}, {"id": 1, "image": "../ground.png"}]}';

	static function main():Void {
		var files = new FakeFileSystem();
		files.files.set("maps/level.tmj", Bytes.ofString(map(TILESETS, LAYERS)));
		files.files.set("maps/kits/props.tsj", Bytes.ofString(PROPS));
		files.files.set("maps/ground.png", Bytes.ofString("2x1"));
		files.files.set("maps/kits/barrel.png", Bytes.ofString("2x2"));
		files.files.set("maps/sky.png", Bytes.ofString("3x1"));
		files.files.set("maps/broken.png", Bytes.ofString("junk"));
		files.files.set("lost/level.tmj", Bytes.ofString(map(TILESETS, "[]")));
		files.files.set("bad/level.tmj", Bytes.ofString(map(TILESETS, "[]")));
		files.files.set("bad/kits/props.tsj", Bytes.ofString('{"type": "tileset", "name": "props"}'));
		files.files.set("broken/level.tmj", Bytes.ofString(map("[]", '[{"type": "tilelayer", "name": "floor", "width": 2, "height": 1, "data": [1]}]')));
		files.files.set("text/level.tmj", Bytes.ofHex("fffe00"));
		var decoder = new FakeImageDecoder();
		var assets = new Assets([new FileSystemSource(files)]);
		var images = new Images(decoder, assets);
		var maps = new TileMaps(assets, images);
		function pump()
			for (_ in 0...10) {
				files.poll();
				assets.poll();
				decoder.poll();
				images.poll();
			}

		var data:TileMapData = null;
		maps.loadTiled("maps/level.tmj", d -> data = d);
		check(data == null, "not called back during the call");
		var warnings = warningsOf(pump);
		check(data != null && data.path == "maps/level.tmj", "loaded, with what it names");
		check(data.map.tilesets.length == 3 && data.map.tilesets[1].name == "props", "the tileset in a file of its own read");
		check(data.imagePaths.join(",") == "maps/ground.png,maps/ground.png,maps/kits/barrel.png,maps/kits/../ground.png,maps/sky.png,maps/broken.png",
			"each image the map names, in the order it names them, once for each transparent color");
		check(data.transparentColors.join(",") == [0xff070707, 0, 0, 0, 0, 0].join(","), "each image's transparent color");
		var keyed = data.images[0], plain = data.images[1];
		check(keyed != null && keyed.width == 2 && keyed.height == 1 && keyed.pixels.getInt32(0) == 0, "the transparent color's pixels transparent");
		check(plain != null && plain != keyed && plain.pixels.get(3) == 7, "the same image without a transparent color drawn as it is");
		check(data.images[2].width == 2 && data.images[4].width == 3, "a collection's tile's image beside its tileset, an image layer's in a group");
		check(data.images[5] == null && warnings.length == 1 && warnings[0].indexOf("maps/broken.png") >= 0,
			"an image that won't decode null, logged with its path");
		check(data.findImage("maps/ground.png", 0xff070707) == 0
			&& data.findImage("maps/ground.png") == 1
			&& data.findImage("maps/sky.png") == 4,
			"an image found by its path and transparent color");
		check(data.findImage("maps/none.png") == -1 && data.findImage("maps/sky.png", 0xff000000) == -1, "an image the map doesn't name");

		var why:String = null;
		maps.loadTiled("lost/level.tmj", d -> data = null, message -> why = message);
		pump();
		check(why != null && why.indexOf("lost/kits/props.tsj") >= 0, 'a missing tileset fails the load, naming it: $why');
		why = null;
		maps.loadTiled("bad/level.tmj", d -> data = null, message -> why = message);
		pump();
		check(why != null && why.indexOf("bad/kits/props.tsj") >= 0, 'a broken tileset fails the load, naming it: $why');
		why = null;
		maps.loadTiled("broken/level.tmj", d -> data = null, message -> why = message);
		pump();
		check(why != null
			&& StringTools.startsWith(why, "broken/level.tmj")
			&& why.indexOf("floor") >= 0, 'a broken map fails, naming it: $why');
		why = null;
		maps.loadTiled("text/level.tmj", d -> data = null, message -> why = message);
		pump();
		check(why != null && why.indexOf("UTF-8") >= 0, 'a file that isn\'t UTF-8 fails: $why');
		why = null;
		maps.loadTiled("none/level.tmj", d -> data = null, message -> why = message);
		pump();
		check(why != null && why.indexOf("none/level.tmj") >= 0, 'a map that isn\'t there fails: $why');
		warnings = warningsOf(() -> {
			maps.loadTiled("bad/level.tmj", d -> data = null);
			pump();
		});
		check(warnings.length == 1 && warnings[0].indexOf("bad/kits/props.tsj") >= 0, "a failure logged when its callback is omitted");

		var called = false;
		var abort = maps.loadTiled("maps/level.tmj", d -> called = true, message -> called = true);
		files.poll();
		assets.poll();
		abort();
		pump();
		check(!called, "an aborted load doesn't call back");
		abort();
		check(!called, "a second abort doesn't do anything");

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
