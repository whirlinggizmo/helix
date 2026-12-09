package helix.formats.tiled;

import haxe.io.Bytes;
import haxe.io.BytesInput;

/** Provides the Tiled readers' reading of parsed JSON: fields of the kinds the format writes, checked, and the paths, colors, global ids
	and cell data the format encodes. Each failure throws a `String` naming the field. */
@:noCompletion
@:allow(helix.formats.tiled)
class TiledJson {
	// Parses a file's text, a failure a String naming the file.
	static function parse(text:String, path:String):Dynamic {
		var json:Dynamic = try haxe.Json.parse(text) catch (e:Dynamic) throw '$path isn\'t JSON: $e';
		if (!isRecord(json))
			throw '$path isn\'t a JSON object';
		return json;
	}

	// Whether a value is a JSON object.
	static function isRecord(value:Dynamic):Bool
		return value != null && Reflect.isObject(value) && !Std.isOfType(value, String) && !Std.isOfType(value, Array);

	// A field of a JSON object, or null.
	static function field(object:Dynamic, name:String):Dynamic
		return object == null ? null : Reflect.field(object, name);

	// A string field, or a default when the field isn't there.
	static function text(object:Dynamic, name:String, fallback = ""):String {
		var value:Dynamic = field(object, name);
		if (value == null)
			return fallback;
		if (!Std.isOfType(value, String))
			throw '"$name" isn\'t a string';
		return value;
	}

	// A number field, or a default when the field isn't there.
	static function number(object:Dynamic, name:String, fallback = 0.):Float {
		var value:Dynamic = field(object, name);
		if (value == null)
			return fallback;
		if (!Std.isOfType(value, Float))
			throw '"$name" isn\'t a number';
		return (value : Float);
	}

	// A whole number field, or a default when the field isn't there.
	static function whole(object:Dynamic, name:String, fallback = 0):Int {
		var value = number(object, name, fallback);
		if (value != Math.ffloor(value) || value < -2147483648. || value > 2147483647.)
			throw '"$name" isn\'t a whole number';
		return Std.int(value);
	}

	// A whole number field the object must have.
	static function required(object:Dynamic, name:String):Int {
		if (field(object, name) == null)
			throw 'it doesn\'t have "$name"';
		return whole(object, name);
	}

	// A boolean field, or a default when the field isn't there.
	static function flag(object:Dynamic, name:String, fallback:Bool):Bool {
		var value:Dynamic = field(object, name);
		if (value == null)
			return fallback;
		if (!Std.isOfType(value, Bool))
			throw '"$name" isn\'t true or false';
		return value;
	}

	// An array field, or an empty array when the field isn't there.
	static function list(object:Dynamic, name:String):Array<Dynamic> {
		var value:Dynamic = field(object, name);
		if (value == null)
			return [];
		if (!Std.isOfType(value, Array))
			throw '"$name" isn\'t an array';
		return value;
	}

	// A color field as 0xAARRGGBB, or a default when the field isn't there or is empty.
	static function color(object:Dynamic, name:String, fallback:Int):Int {
		var value = text(object, name);
		return value == "" ? fallback : parseColor(value, name);
	}

	// A color as Tiled writes it, "#AARRGGBB" or "#RRGGBB" (opaque), the # optional, as 0xAARRGGBB.
	static function parseColor(value:String, name:String):Int {
		var digits = StringTools.startsWith(value, "#") ? value.substr(1) : value;
		if (digits.length != 6 && digits.length != 8)
			throw '"$name" isn\'t a color: $value';
		for (i in 0...digits.length)
			if (!isHexDigit(digits.charCodeAt(i)))
				throw '"$name" isn\'t a color: $value';
		var high = Std.parseInt("0x" + digits.substr(0, digits.length - 4)),
			low = Std.parseInt("0x" + digits.substr(digits.length - 4));
		var parsed = (high << 16) | low;
		return digits.length == 6 ? parsed | 0xff000000 : parsed;
	}

	static function isHexDigit(c:Int):Bool
		return (c >= "0".code && c <= "9".code) || (c >= "a".code && c <= "f".code) || (c >= "A".code && c <= "F".code);

	// A global id as JSON writes it: an unsigned 32-bit number, its flip bits included, as an Int of the same 32 bits.
	static function globalId(value:Dynamic, name:String):Int {
		if (!Std.isOfType(value, Float))
			throw '"$name" isn\'t a number';
		var number:Float = value;
		if (number != Math.ffloor(number) || number < 0 || number > 4294967295.)
			throw '"$name" isn\'t a global tile id: $number';
		return number >= 2147483648.?Std.int(number - 4294967296.)
		:Std.int(number);
	}

	// A path the file names, resolved against the file's directory: an absolute path or a URL is returned as it is.
	static function resolve(directory:String, path:String):String {
		if (path == "" || directory == "" || StringTools.startsWith(path, "/") || path.indexOf(":") >= 0)
			return path;
		return directory + "/" + path;
	}

	// A count of cells from a tile layer's or a chunk's data: an array of global ids, or base64 of little-endian 32-bit ids, uncompressed,
	// zlib or gzip. Zstandard isn't read.
	static function cells(data:Dynamic, encoding:String, compression:String, count:Int, where:String):Array<Int> {
		if (encoding == "" || encoding == "csv") {
			if (!Std.isOfType(data, Array))
				throw '$where\'s data isn\'t an array of global ids';
			var ids:Array<Dynamic> = data;
			if (ids.length != count)
				throw '$where has ${ids.length} cells, not its $count';
			return [for (id in ids) globalId(id, '$where\'s data')];
		}
		if (encoding != "base64")
			throw '$where\'s encoding $encoding isn\'t csv or base64';
		if (!Std.isOfType(data, String))
			throw '$where\'s data isn\'t base64 text';
		var bytes = try haxe.crypto.Base64.decode(StringTools.trim(data)) catch (e:Dynamic) throw '$where\'s data isn\'t base64: $e';
		bytes = switch compression {
			case "":
				bytes;
			case "zlib":
				inflate(bytes, false, count * 4, where);
			case "gzip":
				inflate(bytes, true, count * 4, where);
			case "zstd":
				throw '$where is compressed with Zstandard, which isn\'t read: save it as CSV, or base64 uncompressed, zlib or gzip';
			case other:
				throw '$where\'s compression $other isn\'t zlib, gzip or zstd';
		}
		if (bytes.length != count * 4)
			throw '$where has ${Std.int(bytes.length / 4)} cells, not its $count';
		return [for (i in 0...count) bytes.getInt32(i * 4)];
	}

	// Bytes inflated, as many as a size: a zlib stream (its header and checksum), or a gzip member (its header read past).
	static function inflate(data:Bytes, gzip:Bool, size:Int, where:String):Bytes {
		var input = new BytesInput(data);
		if (gzip) {
			if (data.length < 18 || data.get(0) != 0x1f || data.get(1) != 0x8b || data.get(2) != 8)
				throw '$where\'s data isn\'t gzip';
			var flags = data.get(3), at = 10;
			if (flags & 4 != 0)
				at += 2 + (data.get(at) | data.get(at + 1) << 8);
			for (bit in [8, 16])
				if (flags & bit != 0) {
					while (at < data.length && data.get(at) != 0)
						at++;
					at++;
				}
			if (flags & 2 != 0)
				at += 2;
			if (at >= data.length)
				throw '$where\'s gzip header extends past its data';
			input.position = at;
		}
		var out = Bytes.alloc(size), got = 0;
		try {
			var inflater = new haxe.zip.InflateImpl(input, !gzip, false);
			while (got < size) {
				var read = inflater.readBytes(out, got, size - got);
				if (read <= 0)
					break;
				got += read;
			}
			// A stream of more cells than the layer's is refused as one of fewer is.
			if (got == size && inflater.readBytes(Bytes.alloc(4), 0, 4) > 0)
				got++;
		} catch (e:Dynamic) {
			throw '$where\'s ${gzip ? "gzip" : "zlib"} data is broken: $e';
		}
		if (got > size)
			throw '$where has more cells than its ${Std.int(size / 4)}';
		return got == size ? out : out.sub(0, got);
	}
}
