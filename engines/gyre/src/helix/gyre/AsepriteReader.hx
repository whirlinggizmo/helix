package helix.gyre;

import haxe.io.Bytes;
import helix.formats.text.Utf8Text;
import helix.services.assets.Assets;
import helix.services.images.ImageData;
import helix.services.images.Images;

/** Reads a sprite sheet exported by Aseprite: its JSON, in the hash form or the array form, and the image its `meta.image` names beside
	it, into a `SpriteSheet` (`Resources.loadSpriteSheet`). Linked by that call alone, so a sheet created in code doesn't link a JSON
	reader. The JSON's values are read by `haxe.Json`. The hash form's frames are read in the file's order, which a parsed object doesn't
	retain on every target, by `frameNames`. */
@:noCompletion
@:allow(helix.gyre)
class AsepriteReader {
	// A frame's duration when the file doesn't state one, in milliseconds: Aseprite's own default.
	static inline final DEFAULT_DURATION = 100;

	// Reads the JSON, then decodes its image, and delivers the sheet, its image a resource the sheet retains alone. Returns the abort,
	// after which the callbacks aren't called.
	static function load(resources:Resources, assets:Assets, images:Images, path:String, delivered:SpriteSheet->Void, failed:String->Void):Void->Void {
		var aborted = false, aborts:Array<Void->Void> = [];
		aborts.push(assets.read(path, bytes -> {
			if (aborted)
				return;
			var file = try read(text(bytes)) catch (e:String) {
				failed('$path: $e');
				return;
			}
			var imagePath = Assets.join(path, file.image);
			aborts.push(images.load(imagePath, image -> {
				if (aborted)
					return;
				var cells = file.cells;
				for (i in 0...Std.int(cells.length / SpriteSheet.CELL)) {
					var at = i * SpriteSheet.CELL;
					if (cells[at] + cells[at + 2] > image.width || cells[at + 1] + cells[at + 3] > image.height) {
						failed('$path: frame $i is outside its image $imagePath, ${image.width} by ${image.height}');
						return;
					}
				}
				var sheet = new SpriteSheet(new ResourceHandle(resources.createOwned(image, _ -> {})), 0, 0, cells);
				for (clip in file.clips)
					sheet.addFrames(clip.name, clip.cells, clip.seconds);
				delivered(sheet);
			},
				why -> failed('$path: ' + (StringTools.startsWith(why, imagePath) ? why : '$imagePath: $why'))));
		}, failed));
		return () -> {
			aborted = true;
			for (abort in aborts)
				abort();
		};
	}

	// The file's text, read as UTF-8 without a byte-order mark at its start.
	static function text(bytes:Bytes):String {
		var start = bytes.length >= 3 && bytes.get(0) == 0xEF && bytes.get(1) == 0xBB && bytes.get(2) == 0xBF ? 3 : 0;
		return Utf8Text.decode(bytes, start, bytes.length - start);
	}

	// The sheet a file describes: its image's path, its cells (SpriteSheet.CELL values each) in the file's order, and its clips. Throws a
	// String for a file that isn't Aseprite's sheet.
	static function read(text:String):AsepriteFile {
		var json:Dynamic = try haxe.Json.parse(text) catch (e:Dynamic) throw 'the JSON is broken: $e';
		if (!isRecord(json))
			throw 'it isn\'t a JSON object';
		var frames:Dynamic = Reflect.field(json, "frames");
		var list:Array<Dynamic>;
		if (Std.isOfType(frames, Array))
			list = frames;
		else if (isRecord(frames))
			list = [for (name in frameNames(text)) Reflect.field(frames, name)];
		else
			throw 'it doesn\'t contain Aseprite\'s frames';
		if (list.length == 0)
			throw 'it doesn\'t contain a frame';
		var meta:Dynamic = Reflect.field(json, "meta");
		var image:Dynamic = isRecord(meta) ? Reflect.field(meta, "image") : null;
		if (!Std.isOfType(image, String) || image == "")
			throw 'it doesn\'t name its image (meta.image)';
		var cells:Array<Int> = [], seconds:Array<Float> = [];
		for (i in 0...list.length) {
			var frame:Dynamic = list[i];
			if (!isRecord(frame))
				throw 'frame $i isn\'t an object';
			if (Reflect.field(frame, "rotated") == true)
				throw 'frame $i is rotated, which Aseprite doesn\'t write and isn\'t read';
			var rectangle:Dynamic = Reflect.field(frame, "frame");
			var x = whole(rectangle, "x", i),
				y = whole(rectangle, "y", i),
				w = whole(rectangle, "w", i),
				h = whole(rectangle, "h", i);
			if (x < 0 || y < 0 || w < 1 || h < 1)
				throw 'frame $i\'s rectangle is empty or outside its image';
			// A trimmed frame's place in its source; an untrimmed frame is its source.
			var placed:Dynamic = Reflect.field(frame, "spriteSourceSize"),
				source:Dynamic = Reflect.field(frame, "sourceSize");
			var left = isRecord(placed) ? whole(placed, "x", i) : 0,
				top = isRecord(placed) ? whole(placed, "y", i) : 0;
			var sourceWidth = isRecord(source) ? whole(source, "w", i) : w,
				sourceHeight = isRecord(source) ? whole(source, "h", i) : h;
			if (left < 0 || top < 0 || left + w > sourceWidth || top + h > sourceHeight)
				throw 'frame $i\'s trimmed rectangle is outside its source';
			for (value in [x, y, w, h, left, top, sourceWidth, sourceHeight])
				cells.push(value);
			var duration:Dynamic = Reflect.field(frame, "duration");
			var milliseconds:Float = duration == null ? DEFAULT_DURATION : Std.isOfType(duration, Float) ? (duration : Float) : -1;
			if (!(milliseconds > 0))
				throw 'frame $i\'s duration isn\'t more than 0 milliseconds';
			seconds.push(milliseconds / 1000);
		}
		var clips:Array<AsepriteClip> = [];
		var tags:Dynamic = isRecord(meta) ? Reflect.field(meta, "frameTags") : null;
		if (Std.isOfType(tags, Array))
			for (tag in (tags : Array<Dynamic>)) {
				var name:Dynamic = isRecord(tag) ? Reflect.field(tag, "name") : null;
				if (!Std.isOfType(name, String) || name == "")
					throw 'a tag doesn\'t have a name';
				var from = whole(tag, "from", -1), to = whole(tag, "to", -1);
				if (from < 0 || to < from || to >= list.length)
					throw 'the tag $name\'s frames $from to $to are outside the ${list.length} frames';
				var direction:Dynamic = Reflect.field(tag, "direction");
				var order = switch (direction == null ? "forward" : Std.string(direction)) {
					case "forward": [for (f in from...to + 1) f];
					case "reverse": [for (f in 0...to + 1 - from) to - f];
					// Forward then back, the ends shown once, so a loop doesn't show them twice.
					case "pingpong": [for (f in from...to + 1) f].concat([for (f in 1...to - from) to - f]);
					case "pingpong_reverse": [for (f in 0...to + 1 - from) to - f].concat([for (f in from + 1...to) f]);
					case other: throw 'the tag $name\'s direction $other isn\'t read: forward, reverse, pingpong or pingpong_reverse is';
				}
				var skipped = false;
				for (clip in clips)
					if (clip.name == name)
						skipped = true;
				if (!skipped)
					clips.push({name: name, cells: order, seconds: [for (f in order) seconds[f]]});
			}
		if (clips.length == 0)
			clips.push({name: "default", cells: [for (f in 0...list.length) f], seconds: seconds});
		return {image: image, cells: cells, clips: clips};
	}

	// A whole number field of a JSON object, for frame or tag at (-1 for a tag).
	static function whole(object:Dynamic, name:String, at:Int):Int {
		var value:Dynamic = isRecord(object) ? Reflect.field(object, name) : null;
		if (!Std.isOfType(value, Float) || (value : Float) != Math.ffloor(value))
			throw(at >= 0 ? 'frame $at\'s ' : 'a tag\'s ') + '$name isn\'t a whole number';
		return Std.int(value);
	}

	// Whether a parsed JSON value is an object: not null, a string, a bool, a number or an array.
	static function isRecord(value:Dynamic):Bool {
		return value != null && !Std.isOfType(value, String) && !Std.isOfType(value, Bool) && !Std.isOfType(value, Float) && !Std.isOfType(value, Array);
	}

	// The names of the top-level object's "frames" object, in the file's order, read from JSON that parsed: a parsed object's fields are
	// listed sorted natively, by a hash on the interpreter, and integers first in JavaScript.
	static function frameNames(text:String):Array<String> {
		var scan = new JsonScan(text);
		scan.skipSpace();
		scan.at++; // {
		while (true) {
			scan.skipSpace();
			if (scan.code() == "}".code)
				return [];
			var key = scan.readString();
			scan.skipSpace();
			scan.at++; // :
			scan.skipSpace();
			if (key == "frames" && scan.code() == "{".code) {
				var names = [];
				scan.at++;
				while (true) {
					scan.skipSpace();
					if (scan.code() == "}".code)
						return names;
					names.push(scan.readString());
					scan.skipSpace();
					scan.at++; // :
					scan.skipValue();
					scan.skipSpace();
					if (scan.code() == ",".code)
						scan.at++;
				}
			}
			scan.skipValue();
			scan.skipSpace();
			if (scan.code() == ",".code)
				scan.at++;
		}
	}
}

/** A file's sheet, as `AsepriteReader.read` reads it. */
private typedef AsepriteFile = {
	/** The image's path, relative to the JSON's. */
	var image:String;

	/** The cells, `SpriteSheet.CELL` values each. */
	var cells:Array<Int>;

	/** The clips, a tag's each. */
	var clips:Array<AsepriteClip>;
}

/** A tag's clip: its frames' cells and seconds. */
private typedef AsepriteClip = {
	/** The tag's name. */
	var name:String;

	/** Each frame's cell. */
	var cells:Array<Int>;

	/** Each frame's seconds. */
	var seconds:Array<Float>;
}

/** A place in JSON text that parsed, moved over its strings and values. */
private class JsonScan {
	/** Gets or sets the place, a character's index into the text. */
	public var at = 0;

	final text:String;

	/** Creates a scan at the text's start. */
	public function new(text:String) {
		this.text = text;
	}

	/** Returns the character at the place, or -1 past the end. */
	public function code():Int
		return at < text.length ? StringTools.fastCodeAt(text, at) : -1;

	/** Moves past spaces, tabs and line ends. */
	public function skipSpace():Void
		while (true) {
			var c = code();
			if (c != " ".code && c != "\t".code && c != "\n".code && c != "\r".code)
				return;
			at++;
		}

	/** Reads the string at the place, its escapes decoded, and moves past it. */
	public function readString():String {
		at++;
		var out = new StringBuf();
		while (true) {
			var c = code();
			at++;
			if (c == '"'.code || c < 0)
				return out.toString();
			if (c != "\\".code) {
				out.addChar(c);
				continue;
			}
			var escaped = code();
			at++;
			switch escaped {
				case "b".code:
					out.addChar(8);
				case "f".code:
					out.addChar(12);
				case "n".code:
					out.addChar(10);
				case "r".code:
					out.addChar(13);
				case "t".code:
					out.addChar(9);
				case "u".code:
					var unit = Std.parseInt("0x" + text.substr(at, 4));
					at += 4;
					// A surrogate pair's two units are one code point.
					if (unit >= 0xD800 && unit < 0xDC00 && code() == "\\".code && text.charCodeAt(at + 1) == "u".code) {
						var low = Std.parseInt("0x" + text.substr(at + 2, 4));
						if (low >= 0xDC00 && low < 0xE000) {
							at += 6;
							unit = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00);
						}
					}
					out.addChar(unit);
				case other:
					out.addChar(other);
			}
		}
	}

	/** Moves past the value at the place: a string, an object, an array, or a number, true, false or null. */
	public function skipValue():Void {
		skipSpace();
		var depth = 0;
		while (true) {
			var c = code();
			if (c < 0)
				return;
			if (c == '"'.code)
				readString();
			else if (c == "{".code || c == "[".code) {
				depth++;
				at++;
			} else if (c == "}".code || c == "]".code) {
				if (depth == 0)
					return;
				depth--;
				at++;
			} else if (c == ",".code && depth == 0)
				return;
			else
				at++;
			if (depth == 0 && (c == '"'.code || c == "}".code || c == "]".code))
				return;
		}
	}
}
