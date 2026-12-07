package helix.raylib.internal;

import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import helix.services.assets.Assets;

/** Represents the assets the fonts service reads through: the application's assets, with a BMFont's .fnt read as raylib's LoadBMFont
	reads one. A .fnt's distance field's line, `distanceField` or fontgen's `sdf`, is skipped, so the pages of an sdf, psdf, msdf or
	mtsdf font are loaded as an ordinary glyph atlas, as raylib loads them. Every other file is read as it is. */
@:noCompletion
class FontAssets extends Assets {
	final assets:Assets;

	/** Creates the assets over the application's.

		@param assets  The application's assets, which every read is passed to. */
	public function new(assets:Assets) {
		super([]);
		this.assets = assets;
	}

	/** Reads a whole file through the application's assets, a .fnt without its distance field's line. */
	override public function read(path:String, read:Bytes->Void, ?missing:Void->Void, ?failed:String->Void):Void->Void {
		if (haxe.io.Path.extension(path).toLowerCase() != "fnt")
			return assets.read(path, read, missing, failed);
		return assets.read(path, bytes -> read(withoutField(bytes)), missing, failed);
	}

	// A .fnt's bytes without each line whose tag is distanceField or sdf, its leading spaces and tabs skipped.
	static function withoutField(bytes:Bytes):Bytes {
		var out = new BytesBuffer(), start = 0, length = bytes.length;
		while (start < length) {
			var end = start;
			while (end < length && bytes.get(end) != "\n".code)
				end++;
			if (end < length)
				end++;
			if (!isField(bytes, start, end))
				out.addBytes(bytes, start, end - start);
			start = end;
		}
		return out.getBytes();
	}

	// Whether the line from start to end is tagged distanceField or sdf.
	static function isField(bytes:Bytes, start:Int, end:Int):Bool {
		var at = start;
		while (at < end && (bytes.get(at) == " ".code || bytes.get(at) == "\t".code))
			at++;
		return isTagged(bytes, at, end, "distanceField") || isTagged(bytes, at, end, "sdf");
	}

	// Whether the line from at to end starts with the tag, followed by a space or the line's end.
	static function isTagged(bytes:Bytes, at:Int, end:Int, tag:String):Bool {
		if (end - at < tag.length || bytes.getString(at, tag.length) != tag)
			return false;
		at += tag.length;
		if (at == end)
			return true;
		var next = bytes.get(at);
		return next == " ".code || next == "\t".code || next == "\r".code || next == "\n".code;
	}
}
