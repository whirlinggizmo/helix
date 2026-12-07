import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.ColorChannels;
import helix.platform.Filter;
import helix.platform.MipmapFilter;
import helix.platform.Sampling;
import helix.platform.TextureFormat;
import helix.platform.Wrap;

/** Checks helix-platform's own values, built with -lib helix-platform alone so the libraries above it aren't visible: a sampling's parts, texture formats' level sizes, and the enum abstracts read as their names; and, where there is a
	file system (the interpreter and hxcpp), `NativeFileSystemAdapter`'s file information and listing; and in hxcpp,
	`StbFontRasterizerAdapter` refusing bytes that aren't a font, a font cut short and one whose glyphs lie outside its glyf table, through
	its failure callback. Executed by helix.py test on the
	interpreter and Node. */
class PlatformTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	#if sys
	// Waits a millisecond between polls. The interpreter's Sys.sleep sleeps for less by the processor time its yield used. On Windows
	// that time moves in steps of 15.6 ms, so beside busy worker threads the sleep can be negative, and OCaml's Windows sleep
	// never returns from a negative one (Haxe 4.3.7). The interpreter's own delay sleeps for the time requested.
	static inline function pause():Void {
		#if eval
		eval.vm.NativeThread.delay(.001);
		#else
		Sys.sleep(.001);
		#end
	}

	// Waits for a file system's answer, polling it: the native adapter responds at a later poll, from its worker thread.
	static function await(files:helix.platform.IFileSystem, ask:(Dynamic->Void)->Void):Dynamic {
		var answer:Dynamic = null, answered = false;
		ask(value -> {
			answer = value;
			answered = true;
		});
		var until = Sys.time() + 10;
		while (!answered && Sys.time() < until) {
			files.poll();
			pause();
		}
		check(answered, "the file system responded within 10 seconds");
		return answer;
	}

	// A file's size and time, its directory's listing, and what is missing, on a directory of the tests' own.
	static function fileSystem():Void {
		var directory = "build/tests/platform-files";
		// Removes a file, a link or a directory, never traversing a link: a link remaining from a failed run is deleted as an entry.
		function remove(path:String):Void {
			for (delete in [sys.FileSystem.deleteFile, sys.FileSystem.deleteDirectory])
				try {
					delete(path);
					return;
				} catch (_:Dynamic) {}
			if (!sys.FileSystem.exists(path))
				return;
			for (entry in sys.FileSystem.readDirectory(path))
				remove('$path/$entry');
			sys.FileSystem.deleteDirectory(path);
		}
		remove(directory);
		var files:helix.platform.IFileSystem = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({directory: directory});
		function info(path:String):Dynamic
			return await(files,
				done -> files.getInfo(path, (size, modified) -> done({size: size, modified: modified}), () -> done("missing"), why -> done('failed: $why')));
		function list(path:String):Dynamic
			return await(files, done -> files.list(path, names -> done(names.join(",")), () -> done("missing"), why -> done('failed: $why')));
		check(list("") == "", "a root not yet written doesn't list anything");
		var before = Date.now().getTime() / 1000;
		for (path in ["a.txt", "sub/b.bin", "sub/deep/c.txt", "sub-x.txt"])
			check(await(files, done -> files.write(path, haxe.io.Bytes.ofString('of $path'), () -> done(true), why -> done(why))) == true, 'write $path');
		var a:Dynamic = info("a.txt");
		check(a.size == 8, "a file's size: " + '${a.size}');
		check(a.modified > before - 2
			&& a.modified < Date.now().getTime() / 1000 + 2, "a file's time, seconds since the epoch: " + '${a.modified}');
		check(info("sub") == "missing", "a directory doesn't have file information");
		check(info("nope.txt") == "missing", "a missing file doesn't have any");
		check(info("bad path") == 'failed: Invalid file path: "bad path" contains a character other than letters, digits, _, - and .',
			"an invalid path fails, stating why");
		check(list("") == "a.txt,sub-x.txt,sub/", 'the root: files, and directories ending in a slash, sorted: ${list("")}');
		check(list("sub") == "b.bin,deep/" && list("sub/deep") == "c.txt", "a directory's own entries");
		check(list("a.txt") == "missing" && list("nope") == "missing", "a file or a missing path isn't a directory");
		check(list("../x") == 'failed: Invalid file path: "../x" contains ".."', "an invalid directory fails, stating why");

		// Writes at once into directories not yet created: each creates the directories above its file while the others create them too.
		var problems:Array<String> = [];
		for (round in 0...25) {
			var left = 8;
			for (i in 0...8)
				files.write('fresh$round/a/b/c/d/$i.txt', haxe.io.Bytes.ofString("x"), () -> left--, why -> {
					left--;
					problems.push(why);
				});
			var until = Sys.time() + 10;
			while (left > 0 && Sys.time() < until) {
				files.poll();
				pause();
			}
			if (left > 0)
				problems.push('round $round: $left writes unanswered');
		}
		check(problems.length == 0, 'writes at once into directories not yet created: $problems');

		// Links under the root: a path through one reaches its target, and deleteFiles deletes the links and retains their targets.
		var outside = "build/tests/platform-outside";
		remove(outside);
		sys.FileSystem.createDirectory('$outside/kept');
		sys.io.File.saveContent('$outside/kept/a.txt', "kept");
		sys.io.File.saveContent('$outside/b.txt', "kept");
		var windows = Sys.systemName() == "Windows";
		function link(name:String, target:String, isDirectory:Bool, ?under:String):Void {
			var from = haxe.io.Path.join([sys.FileSystem.fullPath(under == null ? directory : under), name]),
				to = sys.FileSystem.fullPath(target);
			var made = windows ? Sys.command("cmd", [
				"/c",
				"mklink",
				isDirectory ? "/J" : "",
				from.split("/").join("\\"),
				to.split("/").join("\\"),
				">nul"
			].filter(a -> a != "")) : Sys.command("ln", ["-s", to, from]);
			check(made == 0, 'a link created, $name to $target');
		}
		link("linked", '$outside/kept', true);
		link("linked.txt", '$outside/b.txt', false);
		check(await(files, done -> files.write("linked/new.txt", haxe.io.Bytes.ofString("new"), () -> done(true), why -> done(why))) == true
			&& sys.FileSystem.exists('$outside/kept/new.txt'),
			"a write through a linked directory reaches its target");
		check(await(files, done -> files.deleteFiles(() -> done(true), why -> done(why))) == true, "deleteFiles with links under the root");
		check(list("") == "", 'the root emptied, its links deleted: ${list("")}');
		check(sys.FileSystem.exists('$outside/kept/a.txt')
			&& sys.FileSystem.exists('$outside/kept/new.txt')
			&& sys.io.File.getContent('$outside/b.txt') == "kept",
			"the links' targets retained");
		// The tools' removeDirectory removes a link under it the same way.
		var tooled = "build/tests/platform-tools";
		remove(tooled);
		sys.FileSystem.createDirectory('$tooled/sub');
		link("linked", '$outside/kept', true, '$tooled/sub');
		link("linked.txt", '$outside/b.txt', false, tooled);
		helix.platform.tools.Files.removeDirectory(tooled);
		check(!sys.FileSystem.exists(tooled)
			&& sys.FileSystem.exists('$outside/kept/a.txt')
			&& sys.io.File.getContent('$outside/b.txt') == "kept",
			"Files.removeDirectory removes links and retains their targets");
		remove(outside);
		remove(directory);
	}
	#end

	#if cpp
	// stb_truetype's adapter refusing bytes that aren't a font before stb_truetype reads them: text, a font cut short (its tables past
	// the bytes), and a font whose glyph places lie outside its glyf table, each reported through failed with a message, as the canvas
	// adapter reports them; the whole font still rasterized and opened.
	static function fontRasterizer():Void {
		var rasterizer = new helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter();
		function await(start:(String->Void)->Void):String {
			var answer:Null<String> = null;
			start(value -> answer = value);
			var until = Sys.time() + 10;
			while (answer == null && Sys.time() < until) {
				rasterizer.poll();
				pause();
			}
			check(answer != null, "the rasterizer responded within 10 seconds");
			return answer;
		}
		function rasterize(bytes:haxe.io.Bytes):String
			return await(done -> rasterizer.rasterize(bytes, 20, ["A".code], (glyphs, _, _, _) -> done(glyphs[0].found ? "rasterized" : "missing"), done));
		function open(bytes:haxe.io.Bytes):String
			return await(done -> rasterizer.openFont(bytes, font -> {
				rasterizer.closeFont(font);
				done("opened");
			}, done));
		var font = sys.io.File.getBytes("libs/formats/tests/assets/JetBrainsMono-Regular.ttf");
		check(rasterize(font) == "rasterized" && open(font) == "opened", "a font is rasterized and opened");
		var text = haxe.io.Bytes.ofString("# A README\n\nNot a font, but long enough to hold a table directory's header and records.\n");
		var cut = font.sub(0, 4096);
		// The font's loca, its glyph places, pointing past the glyf table's end.
		var damaged = font.sub(0, font.length);
		for (i in 0...damaged.get(4) << 8 | damaged.get(5)) {
			var record = 12 + 16 * i;
			if (damaged.getString(record, 4) == "loca") {
				var at = damaged.get(record + 8) << 24 | damaged.get(record + 9) << 16 | damaged.get(record + 10) << 8 | damaged.get(record + 11);
				for (j in 0...16)
					damaged.set(at + j, 0xff);
			}
		}
		for (refused in [
			{bytes: text, named: "text"},
			{bytes: cut, named: "a font cut short"},
			{bytes: damaged, named: "a font whose glyphs lie outside glyf"}
		]) {
			var rasterizeWhy = rasterize(refused.bytes),
				openWhy = open(refused.bytes),
				named = refused.named;
			check(StringTools.startsWith(rasterizeWhy, "Font rasterize failed: not a TrueType or OpenType font")
				&& StringTools.startsWith(openWhy, "Font open failed: not a TrueType or OpenType font"),
				'$named fails through failed, rasterized and opened: $rasterizeWhy; $openWhy');
		}
		rasterizer.dispose();
	}
	#end

	static function main():Void {
		// An application's company and product, each one directory's name on every OS.
		var name = helix.platform.FilePath.isDirectoryName;
		check(name("Whirling Gizmo") && name("asteroids-2") && name("Ünïcode"), "directory names: spaces, digits and letters of any script");
		check(!name("") && !name(".") && !name("..") && !name("a/b") && !name("a\\b") && !name("a:b") && !name("what?"),
			"directory names: not empty, . or .., and without a separator or reserved character");
		check(!name("trailing ") && !name("trailing.") && !name([for (_ in 0...65) "x"].join("")),
			"directory names: without a space or . at the end, 64 characters at most");

		// The paths a file system accepts, and why one is refused.
		var why = helix.platform.FilePath.whyInvalid;
		check(why("levels/1.json") == null && why("a-b_c.D9") == null, "paths: plain names joined by /");
		check(why("") == "Invalid file path: the path is empty"
			&& why("/a") == 'Invalid file path: "/a" is absolute'
			&& why("a//b") == 'Invalid file path: "a//b" contains an empty name'
			&& why("a/./b") == 'Invalid file path: "a/./b" contains "."',
			"paths: empty, absolute, an empty name and . each reported");
		check(why([for (_ in 0...257) "x"].join("")).indexOf("is longer than 256 characters") > 0, "paths: 256 characters at most");

		// A page's finger ids: each landing finger receives the smallest id not in use by any finger down.
		var ids = new helix.platform.adapters.shared.FingerIds();
		check(ids.land(901) == 0 && ids.land(902) == 1, "two fingers land: ids 0 and 1");
		check(ids.find(902) == 1 && ids.find(903) == -1, "a finger down found by its pointer, one not down -1");
		check(ids.lift(901) == 0 && ids.land(903) == 0 && ids.land(904) == 2, "the first lifts: the next reuses 0, the one after receives 2");
		check(ids.lift(905) == -1, "a pointer not down doesn't lift anything");

		// A sampling stores its filter and wraps in a small value, and with* change one part.
		var sampling = new Sampling(Linear, Repeat, Mirror);
		check(sampling.filter == Linear && sampling.wrapU == Repeat && sampling.wrapV == Mirror && (sampling : Int) < Sampling.COUNT,
			"Sampling stores its filter and wraps");
		check(sampling.withFilter(Nearest).filter == Nearest
			&& sampling.withFilter(Nearest).wrapU == Repeat, "withFilter changes the filter alone");
		check(sampling.withWrap(Clamp, Clamp).wrapV == Clamp
			&& sampling.withWrap(Clamp, Clamp).filter == Linear, "withWrap changes the wraps alone");
		check(Sampling.NEAREST.filter == Nearest && Sampling.LINEAR.filter == Linear && Sampling.LINEAR.wrapU == Clamp, "The two clamped samplings");
		// The mipmap filter follows the filter unless provided; anisotropy rounds down to a power of two, at most 16.
		check(sampling.mipmapFilter == Linear && Sampling.NEAREST.mipmapFilter == Nearest && sampling.anisotropy == 1,
			"The mipmap filter defaults to the filter's, the anisotropy to 1");
		var mipped = new Sampling(Nearest, Clamp, Repeat, None, 6);
		check(mipped.mipmapFilter == None
			&& mipped.anisotropy == 4
			&& new Sampling(Linear, Clamp, Clamp, Linear,
				40).anisotropy == 16
					&& mipped.withMipmapFilter(Linear)
						.mipmapFilter == Linear
					&& mipped.withMipmapFilter(Linear)
						.anisotropy == 4
					&& mipped.withAnisotropy(8)
						.anisotropy == 8
					&& mipped.withAnisotropy(8)
						.wrapV == Repeat
					&& mipped.withFilter(Linear)
						.mipmapFilter == None,
			"Mipmap filter and anisotropy stored, and changed alone");
		var seen = new Map<Int, Bool>();
		for (filter in [Filter.Nearest, Filter.Linear])
			for (u in [Clamp, Repeat, Mirror])
				for (v in [Clamp, Repeat, Mirror])
					for (mipmaps in [MipmapFilter.None, MipmapFilter.Nearest, MipmapFilter.Linear])
						for (anisotropy in [1, 2, 4, 8, 16])
							seen.set(new Sampling(filter, u, v, mipmaps, anisotropy), true);
		check(Lambda.count(seen) == 270 && [for (s in seen.keys()) s].filter(s -> s < 0 || s >= Sampling.COUNT).length == 0,
			"Every combination distinct and under COUNT");

		// Level sizes: blocks of 4x4 of 16 bytes, or bytes a texel.
		check((Astc4x4 : TextureFormat).levelBytes(5, 3) == 32
			&& (Bc7 : TextureFormat).levelBytes(4, 4) == 16, "Compressed: 16 bytes a 4x4 block");
		check((Rgba8 : TextureFormat).levelBytes(5, 3) == 60
			&& (Rgba16f : TextureFormat).levelBytes(5, 3) == 120, "Uncompressed: 4 or 8 bytes a texel");

		// The enum abstracts read as their names where typed (helix.platform.macros.EnumNames), staying numbers.
		var blend = BlendFactor.SourceAlpha,
			format = TextureFormat.Etc2Rgba8,
			wrap = Wrap.Mirror;
		check(Std.string(blend) == "SourceAlpha" && '$format' == "Etc2Rgba8" && "" + wrap == "Mirror" && (blend : Int) == 6,
			"BlendFactor, TextureFormat, Wrap by name, still their numbers");
		// A blend stores its six fields, the alpha's defaulting to the color's.
		var separate = new Blend(DestinationColor, OneMinusSourceAlpha, ReverseSubtract, Zero, SourceAlphaSaturated, Max),
			same = new Blend(SourceColor, OneMinusDestinationAlpha, Subtract);
		check(separate.colorSource == DestinationColor
			&& separate.colorDestination == OneMinusSourceAlpha
			&& separate.colorOperation == ReverseSubtract
			&& separate.alphaSource == Zero
			&& separate.alphaDestination == SourceAlphaSaturated
			&& separate.alphaOperation == Max
			&& same.alphaSource == SourceColor
			&& same.alphaDestination == OneMinusDestinationAlpha
			&& same.alphaOperation == Subtract,
			"Blend: six fields, the alpha's defaulting to the color's");
		check(Blend.OPAQUE.colorSource == One
			&& Blend.OPAQUE.alphaDestination == Zero
			&& Blend.ALPHA.alphaSource == One
			&& Blend.ALPHA.colorSource == SourceAlpha
			&& Blend.ADDITIVE.colorDestination == One,
			"Blend's OPAQUE, ALPHA and ADDITIVE");
		var channels:ColorChannels = Red | Alpha;
		check(channels.hasChannels(Red)
			&& channels.hasChannels(Red | Alpha)
			&& !channels.hasChannels(Green)
			&& (channels : Int) == 9 && ColorChannels.All.hasChannels(Red | Green | Blue | Alpha),
			"ColorChannels combined with |");

		#if sys
		fileSystem();
		#end
		#if cpp
		fontRasterizer();
		#end

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
