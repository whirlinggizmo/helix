import haxe.io.Bytes;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.images.ImageData;
import helix.services.images.Images;

/** Checks Images over fakes: files loaded through Assets and decoded, delivered at a poll and never during the call, failures named by
	path (a file that won't decode, one not found), bytes decoded without a path, bytes decoded for the GPU (the decoder's image, its
	pixels read, a failure, an abort not calling back), loads and decodes aborted (and an abort after the callback not changing
	anything), and the callbacks not called after dispose. */
class ImagesTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function main():Void {
		var files = new FakeFileSystem();
		files.files.set("hero.png", Bytes.ofString("4x2"));
		files.files.set("tiles.png", Bytes.ofString("8x8"));
		files.files.set("bad.png", Bytes.ofString("junk"));
		var decoder = new FakeImageDecoder();
		var assets = new Assets([new FileSystemSource(files)]);
		var images = new Images(decoder, assets);
		function pump()
			for (_ in 0...5) {
				files.poll();
				decoder.poll();
				images.poll();
			}

		var hero:ImageData = null, why = [];
		var abortHero = images.load("hero.png", image -> hero = image);
		check(hero == null, "not called back during the call");
		images.load("bad.png", _ -> {}, message -> why.push(message));
		images.load("none.png", _ -> {}, message -> why.push(message));
		pump();
		check(hero != null && hero.path == "hero.png" && hero.width == 4 && hero.height == 2 && hero.pixels.length == 32 && hero.pixels.get(0) == 7,
			"loaded and decoded: its path, size and pixels");
		check(why.length == 2 && why.join("|").indexOf("bad.png") >= 0 && why.join("|").indexOf("none.png") >= 0,
			"a file that won't decode, and one not found, fail by name");
		abortHero();
		check(hero.width == 4, "an abort after the callback doesn't change anything");

		var tiles:ImageData = null;
		var abortTiles = images.load("tiles.png", image -> tiles = image);
		files.poll();
		abortTiles();
		pump();
		check(tiles == null, "a load aborted in flight doesn't call back");

		var embedded:ImageData = null, bad = "";
		images.decode(Bytes.ofString("2x3"), image -> embedded = image);
		images.decode(Bytes.ofString("junk"), _ -> {}, message -> bad = message);
		var abortDecode = images.decode(Bytes.ofString("1x1"), _ -> throw "an aborted decode called back");
		abortDecode();
		pump();
		check(embedded != null && embedded.path == "" && embedded.width == 2 && embedded.height == 3, "bytes decoded, without a path");
		check(bad == "not an image", "bytes that won't decode fail");

		var forGpu:helix.platform.IDecodedImage = null, gpuBad = "";
		images.decodeForGpu(Bytes.ofString("3x2"), image -> forGpu = image);
		images.decodeForGpu(Bytes.ofString("junk"), _ -> {}, message -> gpuBad = message);
		var abortForGpu = images.decodeForGpu(Bytes.ofString("1x1"), _ -> throw "an aborted decode for the GPU called back");
		check(forGpu == null, "a decode for the GPU isn't called back during the call");
		decoder.poll();
		abortForGpu();
		pump();
		check(forGpu != null && forGpu.width == 3 && forGpu.height == 2 && forGpu.pixels().length == 24 && forGpu.pixels().get(0) == 7,
			"bytes decoded for the GPU: the decoder's image, its pixels read");
		forGpu.dispose();
		check(gpuBad == "not an image", "bytes that won't decode for the GPU fail");

		// A file as it is encoded, decoded for the GPU beside it.
		var kept:helix.services.images.EncodedImageData = null, keptWhy = [];
		var abortKept = images.loadAsEncoded("hero.png", image -> kept = image);
		check(kept == null, "a file loaded as encoded isn't called back during the call");
		images.loadAsEncoded("bad.png", _ -> {}, message -> keptWhy.push(message));
		images.loadAsEncoded("none.png", _ -> {}, message -> keptWhy.push(message));
		var abortTile = images.loadAsEncoded("tiles.png", _ -> throw "an aborted load called back");
		files.poll();
		abortTile();
		pump();
		check(kept != null && kept.path == "hero.png" && kept.width == 4 && kept.height == 2 && kept.encoded.toString() == "4x2",
			"loaded as encoded: its path, its size and its file's bytes");
		abortKept();
		var once = kept.takeDecoded();
		check(once != null && once.width == 4 && kept.takeDecoded() == null, "and the image decoded for the GPU, returned once");
		once.dispose();
		var pixels:ImageData = null;
		images.decode(kept.encoded, image -> pixels = image);
		pump();
		check(pixels != null && pixels.pixels.length == 32, "whose bytes are decoded to pixels");
		check(keptWhy.length == 2 && keptWhy.join("|").indexOf("bad.png") >= 0 && keptWhy.join("|").indexOf("none.png") >= 0,
			"a file that won't decode, and one not found, fail by name");

		var late:ImageData = null;
		images.load("hero.png", image -> late = image);
		images.dispose();
		pump();
		check(late == null, "the callback not called after dispose");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
