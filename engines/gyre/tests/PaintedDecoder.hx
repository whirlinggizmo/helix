import haxe.io.Bytes;
import helix.platform.IImageDecoder;

/** Decodes "W x H" text as a W by H image whose bytes are all 7, as helix-services' `FakeImageDecoder` does, "WxH AARRGGBB" as one
	filled with that color, and "WxH AARRGGBB AARRGGBB ..." as strips of equal width of each color in turn, left to right, at its next
	poll while the decodes don't wait. Anything else fails. Gyre's renderer tests draw its images and fonts' pages. */
class PaintedDecoder implements IImageDecoder {
	/** Gets or sets whether the decodes wait: while true, a poll doesn't deliver any. */
	public var hold = false;

	/** Gets how many decodes were requested. */
	public var requestCount(default, null) = 0;

	final pending:Array<Void->Void> = [];

	/** Creates the decoder. */
	public function new() {}

	/** Calls back at the next poll while the decodes don't wait. */
	public function decode(encoded:Bytes, decoded:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void {
		var size = ~/^(\d+)x(\d+)((?: [0-9a-fA-F]{8})*)$/;
		var text = encoded.toString();
		requestCount++;
		pending.push(() -> if (size.match(text)) {
			var w = Std.parseInt(size.matched(1)),
				h = Std.parseInt(size.matched(2));
			var pixels = Bytes.alloc(w * h * 4);
			var colors = [
				for (hex in StringTools.trim(size.matched(3)).split(" "))
					if (hex != "") (Std.parseInt("0x" + hex.substr(0, 4)) << 16) | Std.parseInt("0x" + hex.substr(4))
			];
			if (colors.length == 0)
				pixels.fill(0, pixels.length, 7);
			else
				for (i in 0...w * h) {
					// Each color a strip of equal width, left to right.
					var color = colors[Std.int((i % w) * colors.length / w)];
					pixels.set(i * 4, (color >> 16) & 0xff);
					pixels.set(i * 4 + 1, (color >> 8) & 0xff);
					pixels.set(i * 4 + 2, color & 0xff);
					pixels.set(i * 4 + 3, (color >>> 24) & 0xff);
				}
			decoded(pixels, w, h);
		} else failed("not an image"));
	}

	/** Delivers what was decoded. */
	public function decodeForGpu(encoded:Bytes, decoded:helix.platform.IDecodedImage->Void, failed:String->Void):Void
		decode(encoded, (pixels, width, height) -> decoded(new helix.platform.adapters.shared.PixelsImage(width, height, pixels)), failed);

	/** Delivers the decodes requested, unless they wait. */
	public function poll():Void {
		if (hold)
			return;
		var now = pending.copy();
		pending.resize(0);
		for (f in now)
			f();
	}

	/** Doesn't do anything. */
	public function dispose():Void {}
}
