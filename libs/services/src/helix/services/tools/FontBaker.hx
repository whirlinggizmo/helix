package helix.services.tools;

import haxe.macro.Expr;
#if macro
import haxe.DynamicAccess;
import haxe.Json;
import haxe.io.Path;
import haxe.macro.Context;
import helix.platform.tools.Downloads;
import helix.platform.tools.Scratch;
import sys.FileSystem;
import sys.io.File;
#end
#if cpp
import haxe.io.Bytes;
import haxe.io.Path;
import helix.formats.png.PngFile;
import helix.formats.truetype.TrueTypeTables;
import helix.platform.RasterGlyph;
import helix.platform.adapters.filesystem.native.NativeFileSystemAdapter;
import helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter;
import helix.platform.adapters.imagedecoder.stb.StbImageDecoderAdapter;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.fonts.FontData;
import helix.services.fonts.FontKind;
import helix.services.fonts.Fonts;
import helix.services.fonts.Kerning;
import helix.services.images.Images;
import sys.FileSystem;
import sys.io.File;
#end

/** Provides a build-time macro that bakes a TrueType or OpenType font into BMFont files, so the application reads the font without a
	font rasterizer (`Fonts.loadBmFont`, Gyre's `Resources.loadBmFontData`).

	At each size, a `.fnt` in BMFont's text format and one gray PNG page are written, named `<name>-<size>`. The glyphs are the native
	runtime's: rasterized by helix-platform's stb_truetype adapter and packed by `Fonts.packFont`, as `Fonts.load` packs them in a native
	application. Each font is then read back through `Fonts.loadBmFont` and compared with what was packed, glyph by glyph and texel by
	texel, and a difference fails the build. The `.fnt` contains whole pixels: each glyph's advance and the kerning pairs are rounded,
	and the line gap is omitted.

	`bake` is called once for each font in the application's code, and executes while the application builds, for any target. The
	baker is a native application, built with hxcpp into the user's cache the first time, so hxcpp and its C++ compiler are required.
	A font is baked again only when the font file, the sizes or the options change, or a file the baker writes is missing.

	```haxe
	FontBaker.bake("fonts/ui.ttf", "assets/fonts", [20, 32]);
	``` */
class FontBaker {
	/** Bakes a font at each size into the directory, while the application builds.

		The build fails when the font isn't a TrueType or OpenType font, a size is under 1, a codepoint range is malformed, hxcpp's build
		of the baker fails, or a baked font reads back otherwise.

		@param font  The `.ttf` or `.otf` file, relative to where the build executes.
		@param directory  The directory the files are written to, relative to where the build executes. Created when missing.
		@param sizes  The sizes in pixels, each the font's ascent to its descent, as `Fonts.load`'s size.
		@param options  Optional. The files' name, the characters, and signed distances, as `FontBakeOptions` has them; when omitted,
			every option is at its default. */
	public static macro function bake(font:String, directory:String, sizes:Array<Int>, ?options:ExprOf<FontBakeOptions>):Expr {
		var pos = Context.currentPos();
		var provided:Dynamic = options == null
			|| options.expr.match(EConst(CIdent("null"))) ? {} : try haxe.macro.ExprTools.getValue(options) catch (_:Dynamic)
				Context.error("font: the options are an object literal of constants (name, codepoints, distanceField)", options.pos);
		try
			run(font, directory, sizes, provided)
		catch (e:String)
			Context.error('font: $e', pos);
		Context.registerModuleDependency(Context.getLocalModule(), font);
		return macro null;
	}

	#if macro
	static inline final CODEPOINTS = "32-126,160-255";

	// The font baked when its record differs or a file is missing: the baker built natively, then executed with the font, the
	// directory, the name, the kind, the codepoints and the sizes.
	static function run(font:String, directory:String, sizes:Array<Int>, options:FontBakeOptions):Void {
		if (!FileSystem.exists(font) || FileSystem.isDirectory(font))
			throw '$font isn\'t a file';
		if (sizes.length == 0)
			throw "a size is required";
		for (size in sizes)
			if (size < 1)
				throw 'a size is 1 pixel or more, not $size';
		var name = options.name != null ? options.name : Path.withoutExtension(Path.withoutDirectory(font)),
			codepoints = options.codepoints != null ? options.codepoints : CODEPOINTS,
			distance = options.distanceField == true;
		var fontPath = FileSystem.fullPath(font);
		FileSystem.createDirectory(directory);
		var out = FileSystem.fullPath(directory);
		var stat = FileSystem.stat(fontPath);
		var stamp = [
			version(),
			fontPath,
			'${stat.size}',
			'${stat.mtime.getTime()}',
			codepoints,
			sizes.join(" ")
		].join("|");
		var files = [
			for (size in sizes)
				for (extension in ["fnt", "png"])
					Path.join([out, '$name-$size' + (distance ? "-distance" : "") + '.$extension'])
		];
		var build = Path.join([
			Downloads.cache(),
			"font-baker-" + haxe.crypto.Sha256.encode(library()).substr(0, 12)
		]);
		FileSystem.createDirectory(build);
		var recordPath = Path.join([build, "baked.json"]);
		var record:DynamicAccess<String> = try Json.parse(File.getContent(recordPath)) catch (_:Dynamic) {};
		var key = Path.join([out, name + (distance ? "-distance" : "")]);
		if (record.get(key) == stamp && Lambda.foreach(files, FileSystem.exists))
			return;
		var baked = Scratch.run(baker(build), [fontPath, out, name, distance ? "distance" : "coverage", codepoints].concat(sizes.map(Std.string)));
		if (baked.code != 0)
			throw StringTools.trim(StringTools.replace(baked.err, "font: ", ""));
		Sys.print(baked.out);
		record.set(key, stamp);
		File.saveContent(recordPath, Json.stringify(record));
	}

	// The baker built natively into build, with hxcpp, over this library; its executable's path.
	static function baker(build:String):String {
		var machine = Sys.systemName() == "Windows" ? "" : StringTools.trim(Scratch.run("uname", ["-m"]).out);
		var arch = machine == "arm64" || machine == "aarch64" ? "HXCPP_ARM64" : "HXCPP_M64";
		var built = Scratch.run("haxe", [
			"-lib",
			"helix-services",
			"-main",
			"helix.services.tools.FontBaker",
			"-cpp",
			build,
			"-dce",
			"full",
			"-D",
			"analyzer-optimize",
			"-D",
			arch
		]);
		if (built.code != 0)
			throw 'the baker\'s native build failed (hxcpp and its C++ compiler are required):\n${built.out}${built.err}';
		return Path.join([build, Sys.systemName() == "Windows" ? "FontBaker.exe" : "FontBaker"]);
	}

	// This library's source directory, which names the baker's build directory, so each copy of the library builds its own.
	// The baker's version: a hash of the sources that decide what it writes, so a changed baker bakes every font again.
	static function version():String {
		var sources = [
			for (path in [
				"helix/services/tools/FontBaker.hx",
				"helix/services/fonts/Fonts.hx",
				"helix/platform/adapters/fontrasterizer/stb/StbFontRasterizerAdapter.hx"
			])
				File.getContent(Context.resolvePath(path))
		];
		return haxe.crypto.Sha256.encode(sources.join("\n")).substr(0, 12);
	}

	static function library():String
		return Path.directory(Path.directory(Path.directory(Path.directory(FileSystem.fullPath(Context.resolvePath("helix/services/tools/FontBaker.hx"))))));
	#end

	#if cpp
	// The native baker: FontBaker <font> <directory> <name> <coverage|distance> <codepoints> <size>...
	static function main():Void {
		var args = Sys.args();
		if (args.length < 6)
			fail("FontBaker <font> <directory> <name> <coverage|distance> <codepoints> <size>...");
		var encoded = File.getBytes(args[0]),
			directory = args[1],
			name = args[2],
			distance = args[3] == "distance";
		var codepoints = parseRanges(args[4]);
		FileSystem.createDirectory(directory);
		var rasterizer = new StbFontRasterizerAdapter();
		// Only the rasterizing and the packing are used: the assets and the images are a load's, which the read back has its own of.
		var fonts = new Fonts(rasterizer, null, null);
		for (sizeText in args.slice(5)) {
			var size = Std.parseInt(sizeText);
			if (size == null || size < 1)
				fail('a size is a whole number of pixels, 1 or more, not $sizeText');
			var stem = '$name-$size' + (distance ? "-distance" : "");
			var raster:Null<{
				glyphs:Array<RasterGlyph>,
				ascent:Float,
				descent:Float,
				lineGap:Float
			}> = null;
			var deliver = (glyphs, ascent, descent, lineGap) -> raster = {
				glyphs: glyphs,
				ascent: ascent,
				descent: descent,
				lineGap: lineGap
			};
			// The rasterizer refuses what isn't a font before stb_truetype reads it.
			if (distance)
				fonts.rasterizeDistanceField(encoded, size, codepoints, deliver, message -> fail('${args[0]}: $message'));
			else
				fonts.rasterize(encoded, size, codepoints, deliver, message -> fail('${args[0]}: $message'));
			while (raster == null) {
				Sys.sleep(0.001);
				rasterizer.poll();
			}
			var found = [for (g in raster.glyphs) if (g.found) g];
			var kind:FontKind = distance ? Distance : Coverage;
			var font = fonts.packFont('$stem.png', kind, size, raster.ascent, raster.descent, raster.lineGap, found, kerningsOf(encoded, size, found));
			var atlas = font.atlas,
				gray = Bytes.alloc(atlas.width * atlas.height);
			for (i in 0...gray.length)
				gray.set(i, atlas.pixels.get(i * 4 + 3));
			File.saveBytes(Path.join([directory, '$stem.png']), PngFile.write(atlas.width, atlas.height, 1, gray));
			File.saveContent(Path.join([directory, '$stem.fnt']), fnt(font, name, size, '$stem.png', distance));
			check(font, directory, '$stem.fnt');
			Sys.println('font: $stem.fnt, ${font.glyphs.length} glyphs, ${atlas.width}x${atlas.height}, '
				+ '${FileSystem.stat(Path.join([directory, '$stem.fnt'])).size} + ${FileSystem.stat(Path.join([directory, '$stem.png'])).size} bytes');
		}
		rasterizer.dispose();
	}

	// The .fnt: its line height the ascent to the descent, its base the ascent, each glyph's place and advance, and the kerning pairs, in
	// whole pixels as the format has them. A distance field's line names msdf-bmfont-xml's sdf: stb_truetype's distances, 64 a texel around 128,
	// span 4 texels, FontKind.Distance's, and each glyph is padded by 4 texels. The line is the last, as raylib's LoadBMFont reads the
	// lines by position and expects "chars count" after the pages.
	static function fnt(font:FontData, name:String, size:Int, page:String, distance:Bool):String {
		var base = Math.round(font.ascent),
			lineHeight = Math.round(font.ascent - font.descent),
			padding = distance ? "4,4,4,4" : "0,0,0,0";
		var lines = [
			'info face="$name" size=$size bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=$padding spacing=1,1 outline=0',
			'common lineHeight=$lineHeight base=$base scaleW=${font.atlas.width} scaleH=${font.atlas.height} pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0',
			'page id=0 file="$page"'
		];
		lines.push('chars count=${font.glyphs.length}');
		for (g in font.glyphs)
			lines.push('char id=${g.codepoint} x=${g.x} y=${g.y} width=${g.width} height=${g.height} xoffset=${Math.round(g.offsetX)} '
				+ 'yoffset=${Math.round(g.offsetY) + base} xadvance=${Math.round(g.advance)} page=0 chnl=15');
		var pairs = [for (k in font.kernings) if (Math.round(k.amount) != 0) k];
		if (pairs.length > 0) {
			lines.push('kernings count=${pairs.length}');
			for (k in pairs)
				lines.push('kerning first=${k.first} second=${k.second} amount=${Math.round(k.amount)}');
		}
		if (distance)
			lines.push("distanceField fieldType=sdf distanceRange=4");
		return lines.join("\n") + "\n";
	}

	// The baked font read back through Fonts.loadBmFont, over the files written and the native image decoder: its kind, every glyph's
	// place, offsets and advance as the .fnt rounds them, and its texels, equal to what was packed.
	static function check(font:FontData, directory:String, fnt:String):Void {
		var files = new NativeFileSystemAdapter({directory: directory, readOnly: true}),
			decoder = new StbImageDecoderAdapter();
		var assets = new Assets([new FileSystemSource(files)]),
			images = new Images(decoder, assets);
		var read:Null<FontData> = null, why:Null<String> = null;
		new Fonts(null, assets, images).loadBmFont(fnt, f -> read = f, m -> why = m);
		while (read == null && why == null) {
			Sys.sleep(0.001);
			files.poll();
			assets.poll();
			decoder.poll();
			images.poll();
		}
		if (why != null)
			fail('$fnt doesn\'t read back through Fonts.loadBmFont: $why');
		if (read.kind != font.kind)
			fail('$fnt reads back as ${read.kind}, not ${font.kind}');
		if (read.glyphs.length != font.glyphs.length || read.atlas.width != font.atlas.width || read.atlas.height != font.atlas.height)
			fail('$fnt reads back with ${read.glyphs.length} glyphs on ${read.atlas.width}x${read.atlas.height}');
		for (i in 0...font.glyphs.length) {
			var a = font.glyphs[i], b = read.glyphs[i];
			if (a.codepoint != b.codepoint || a.x != b.x || a.y != b.y || a.width != b.width || a.height != b.height || Math.round(a.offsetX) != b.offsetX
				|| Math.round(a.offsetY) != b.offsetY || Math.round(a.advance) != b.advance)
				fail('$fnt reads back U+${StringTools.hex(a.codepoint, 4)} otherwise');
			for (y in a.y...a.y + a.height)
				for (x in a.x...a.x + a.width) {
					var at = (y * font.atlas.width + x) * 4;
					if (read.atlas.pixels.get(at + 3) != font.atlas.pixels.get(at + 3) || read.atlas.pixels.get(at) != 255)
						fail('$fnt reads back U+${StringTools.hex(a.codepoint, 4)}\'s texels otherwise');
				}
		}
		for (k in font.kernings)
			if (read.getKerning(k.first, k.second) != Math.round(k.amount))
				fail('$fnt reads back the kerning of U+${StringTools.hex(k.first, 4)} and U+${StringTools.hex(k.second, 4)} otherwise');
	}

	// The kerning pairs between the glyphs, in pixels at a size, as Fonts.load reads them.
	static function kerningsOf(encoded:Bytes, size:Float, glyphs:Array<RasterGlyph>):Array<Kerning> {
		var tables = try new TrueTypeTables(encoded) catch (_:Dynamic) null;
		if (tables == null || !tables.hasKerning)
			return [];
		var scale = tables.scaleFor(size), out:Array<Kerning> = [];
		var indices = [for (g in glyphs) tables.glyphIndex(g.codepoint)];
		for (i in 0...glyphs.length)
			if (tables.canKern(indices[i]))
				for (j in 0...glyphs.length) {
					var amount = tables.kerning(indices[i], indices[j]);
					if (amount != 0)
						out.push({first: glyphs[i].codepoint, second: glyphs[j].codepoint, amount: amount * scale});
				}
		return out;
	}

	// "32-126,160-255" as each codepoint, in order.
	static function parseRanges(text:String):Array<Int> {
		var out = [];
		for (part in text.split(",")) {
			var ends = part.split("-").map(s -> Std.parseInt(StringTools.trim(s)));
			if (ends.length > 2 || ends.indexOf(null) >= 0)
				fail('a codepoint range is "first-last" or one codepoint, not $part');
			for (c in ends[0]...ends[ends.length - 1] + 1)
				out.push(c);
		}
		return out;
	}

	static function fail(message:String):Void {
		Sys.stderr().writeString('font: $message\n');
		Sys.exit(1);
	}
	#end
}
