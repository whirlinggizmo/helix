import haxe.io.Bytes;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.fonts.FontData;
import helix.services.fonts.Fonts;
import helix.services.images.Images;

/** Checks Fonts over fakes: a font's glyphs rasterized, a character it lacks omitted, placed apart on a power-of-two atlas (skyline and
	rows), their coverage as the atlas's alpha on white, and their offsets and advances retained; hard-edged glyphs; each load's kind; a
	TrueType font's kerning pairs (a font of three glyphs created for it), in pixels at its size; a font packed from glyph images; a file
	that isn't a font failing; a BMFont's pages stacked onto one atlas, its characters' places on it, offsets from the baseline, its
	invalid-character glyph its .notdef, its kerning pairs, a binary BMFont failing, an sdf distance field read as a Distance font and
	an msdf one or another range failing; and glyphs rasterized from a
	font's bytes, each on its own, as coverage, hard-edged or signed distances, aborted, or failing. */
class FontsTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function main():Void {
		var files = new FakeFileSystem();
		files.files.set("ui.ttf", Bytes.ofString("font"));
		files.files.set("bad.ttf", Bytes.ofString("junk"));
		// A font of three glyphs, A, B and C, whose kern table closes A then B by 50 units and opens B then A by 30, of 1000 from its
		// ascent to its descent.
		files.files.set("kerned.ttf",
			Bytes.ofHex("00010000000500000000000068656164000000000000005c0000003668686561000000000000009400000024686d747800000000000000b800000010636d617000000000000000c80000001c6b65726e00000000000000e40000001e00000000000000000000000000000000000003e8000000000000000000000000000000000000000000000000000000000000000000000000000000000320ff380000000000000000000000000000000000000000000000000000000401f4000001f4000001f4000001f4000000000001000300010000000c00060010000000410003000100020003000000010000001e0001000200000000000000010002ffce00020001001e0000"));
		files.files.set("fonts/pixel.fnt",
			Bytes.ofString('info face="Pixel" size=8\ncommon lineHeight=10 base=8 scaleW=4 scaleH=4 pages=2\npage id=0 file="pixel_0.png"\npage id=1 file="pixel_1.png"\nkernings count=1\nkerning first=65 second=66 amount=-1\nchars count=3\nchar id=-1 x=0 y=0 width=2 height=3 xoffset=0 yoffset=3 xadvance=3 page=0 chnl=15\nchar id=65 x=0 y=0 width=3 height=4 xoffset=1 yoffset=2 xadvance=4 page=0 chnl=15\nchar id=66 x=1 y=1 width=2 height=2 xoffset=0 yoffset=3 xadvance=3 page=1 chnl=15\n'));
		files.files.set("fonts/pixel_0.png", Bytes.ofString("4x4"));
		files.files.set("fonts/pixel_1.png", Bytes.ofString("4x4"));
		var rasterizer = new FakeFontRasterizer(),
			decoder = new FakeImageDecoder();
		var assets = new Assets([new FileSystemSource(files)]);
		var images = new Images(decoder, assets);
		function pump()
			for (_ in 0...8) {
				files.poll();
				rasterizer.poll();
				decoder.poll();
				images.poll();
			}
		function apart(font:FontData):Bool {
			for (a in font.glyphs)
				for (b in font.glyphs)
					if (a != b && a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height)
						return false;
			return true;
		}

		for (packing in [helix.services.fonts.FontPacking.Skyline, helix.services.fonts.FontPacking.Rows]) {
			var fonts = new Fonts(rasterizer, assets, images, {padding: 1, packing: packing}),
				font:FontData = null;
			fonts.load("ui.ttf", 8, [65, 0x4E00, 66, 67], f -> font = f);
			check(font == null, '$packing: not called back during the call');
			pump();
			check(font != null && font.glyphs.length == 3 && font.getGlyph(0x4E00) == null, '$packing: a character the font lacks doesn\'t have a glyph');
			check(font.size == 8 && font.ascent == 6 && font.descent == -2, '$packing: the metrics');
			var w = font.atlas.width;
			check(w == font.atlas.height && w & (w - 1) == 0 && w >= 8, '$packing: a power-of-two atlas');
			var c = font.getGlyph(67);
			check(c.width == 4 && c.height == 8 && c.offsetX == 1 && c.offsetY == -8 && c.advance == 5, '$packing: a glyph\'s size, offsets, advance');
			check(apart(font), '$packing: glyphs placed apart');
			var at = (c.y * w + c.x) * 4;
			check(font.atlas.pixels.get(at) == 255 && font.atlas.pixels.get(at + 3) == 100, '$packing: coverage as alpha on white');
		}

		var hard:FontData = null;
		new Fonts(rasterizer, assets, images).loadBitmap("ui.ttf", 4, [65], f -> hard = f);
		pump();
		var a = hard.getGlyph(65);
		check(hard.atlas.pixels.get((a.y * hard.atlas.width + a.x) * 4 + 3) == 255, "hard-edged: coverage over 80 is full");
		var distance:FontData = null;
		new Fonts(rasterizer, assets, images).loadDistanceField("ui.ttf", 4, [65], f -> distance = f);
		pump();
		check(hard.kind == Bitmap && distance.kind == Distance, "each load's kind");
		check(hard.kernings.length == 0 && hard.getKerning(65, 66) == 0, "a font that can't be read for kerning doesn't have any");

		var kerned:FontData = null;
		new Fonts(rasterizer, assets, images).load("kerned.ttf", 8, [65, 66, 67], f -> kerned = f);
		pump();
		check(kerned.kind == Coverage && kerned.kernings.length == 2,
			'a TrueType font\'s kerning pairs among the characters requested: ${kerned.kernings.length}');
		check(Math.abs(kerned.getKerning(65, 66) + .4) < 1e-9
			&& Math.abs(kerned.getKerning(66, 65) - .24) < 1e-9
			&& kerned.getKerning(65, 67) == 0,
			"in pixels at the size it was loaded at, 0 for a pair it doesn't kern");

		var packed = new Fonts(rasterizer, assets, images).packFont("mine", Bitmap, 10, 8, -2, 0, [
			{
				codepoint: 65,
				found: true,
				width: 2,
				height: 2,
				offsetX: 0,
				offsetY: -2,
				advance: 3,
				pixels: Bytes.ofHex("ff00ff00")
			}
		], [{first: 65, second: 65, amount: -1}]);
		var p = packed.getGlyph(65);
		check(packed.kind == Bitmap
			&& packed.atlas.path == "mine"
			&& p.width == 2
			&& p.advance == 3
			&& packed.getKerning(65, 65) == -1,
			"a font packed from glyph images: its kind, atlas, glyphs and kerning");
		check(packed.atlas.pixels.get((p.y * packed.atlas.width + p.x) * 4 + 3) == 255
			&& packed.atlas.pixels.get((p.y * packed.atlas.width + p.x + 1) * 4 + 3) == 0,
			"its images as alpha");

		var why = "";
		new Fonts(rasterizer, assets, images).load("bad.ttf", 8, [65], _ -> throw "loaded what isn't a font", m -> why = m);
		pump();
		check(why.indexOf("bad.ttf") >= 0, "what isn't a font fails, by name");

		var pixel:FontData = null;
		new Fonts(rasterizer, assets, images).loadBmFont("fonts/pixel.fnt", f -> pixel = f);
		pump();
		check(pixel != null && pixel.atlas.width == 4 && pixel.atlas.height == 8, "a BMFont's two pages stacked onto one atlas");
		var b = pixel.getGlyph(66);
		check(b.x == 1 && b.y == 5 && b.offsetY == -5 && b.advance == 3, "a character on the second page: below the first, offset from the baseline");
		check(pixel.size == 10 && pixel.ascent == 8 && pixel.descent == -2, "its size its line height, its ascent its base");
		check(pixel.kind == Coverage && pixel.kernings.length == 1 && pixel.getKerning(65, 66) == -1 && pixel.getKerning(66, 65) == 0,
			"a BMFont's kerning pairs");
		check(pixel.notdef != null && pixel.notdef.codepoint == -1 && pixel.notdef.advance == 3 && hard.notdef == null,
			"a BMFont's invalid-character glyph (-1) its .notdef; a TrueType font's null");
		// BMFont's binary format, its header bytes that aren't UTF-8 (a browser's toString throws a RangeError for them).
		files.files.set("fonts/binary.fnt", Bytes.ofHex("424d4603010e000000f4908080"));
		why = "";
		new Fonts(rasterizer, assets, images).loadBmFont("fonts/binary.fnt", _ -> throw "loaded a binary BMFont", m -> why = m);
		pump();
		check(why.indexOf("fonts/binary.fnt") >= 0 && why.indexOf("binary BMFont") >= 0, "a binary BMFont file fails, by name: " + why);
		// A distance field: an sdf at a range of 4 is a Distance font, from the distanceField line or fontgen's sdf line; psdf, msdf and
		// another range fail, by name.
		var field = 'common lineHeight=10 base=8 scaleW=4 scaleH=4 pages=1\npage id=0 file="pixel_0.png"\n';
		files.files.set("fonts/sdf.fnt", Bytes.ofString(field + "distanceField fieldType=sdf distanceRange=4\nchar id=65 width=3 height=4\n"));
		files.files.set("fonts/msdf.fnt", Bytes.ofString(field + "distanceField fieldType=msdf distanceRange=4\n"));
		files.files.set("fonts/wide.fnt", Bytes.ofString(field + "distanceField fieldType=sdf distanceRange=8\n"));
		var fontgen = "chars count=1\r\nchar id=65 x=0 y=0 width=3 height=4 xoffset=0 yoffset=2 xadvance=4 page=0 chnl=15\r\nkernings count=0\r\n";
		files.files.set("fonts/fontgen.fnt", Bytes.ofString(StringTools.replace(field, "\n", "\r\n") + fontgen + "sdf mode=sdf size=4"));
		files.files.set("fonts/psdf.fnt", Bytes.ofString(field + fontgen + "sdf mode=psdf size=4"));
		files.files.set("fonts/fontgen-msdf.fnt", Bytes.ofString(field + fontgen + "sdf mode=msdf size=4"));
		files.files.set("fonts/fontgen-wide.fnt", Bytes.ofString(field + fontgen + "sdf mode=sdf size=6"));
		var sdf:FontData = null;
		new Fonts(rasterizer, assets, images).loadBmFont("fonts/sdf.fnt", f -> sdf = f);
		pump();
		check(sdf != null && sdf.kind == Distance && sdf.getGlyph(65).width == 3, "a BMFont with an sdf distance field of range 4 is a Distance font");
		sdf = null;
		new Fonts(rasterizer, assets, images).loadBmFont("fonts/fontgen.fnt", f -> sdf = f);
		pump();
		check(sdf != null && sdf.kind == Distance && sdf.getGlyph(65).advance == 4, "fontgen's sdf line of mode sdf and size 4 is a Distance font");
		for (name => named in [
			"msdf" => "msdf",
			"wide" => "range of 8",
			"psdf" => "psdf",
			"fontgen-msdf" => "msdf",
			"fontgen-wide" => "range of 6"
		]) {
			why = "";
			new Fonts(rasterizer, assets, images).loadBmFont('fonts/$name.fnt', _ -> throw 'loaded fonts/$name.fnt', m -> why = m);
			pump();
			check(why.indexOf('fonts/$name.fnt') >= 0 && why.indexOf(named) >= 0, 'a distance field the fonts don\'t read fails, by its $named: $why');
		}
		var fonts = new Fonts(rasterizer, assets, images), raster:Array<helix.platform.RasterGlyph> = null, metrics = [];
		fonts.rasterize(Bytes.ofString("font"), 8, [65, 0x4E00, 66], (glyphs, ascent, descent, lineGap) -> {
			raster = glyphs;
			metrics = [ascent, descent, lineGap];
		});
		check(raster == null && !rasterizer.sdf, "rasterized from bytes: not called back during the call, as coverage");
		pump();
		check(raster != null && raster.length == 3 && raster[1].codepoint == 0x4E00 && !raster[1].found && raster[2].codepoint == 66,
			"rasterized from bytes: a glyph for each character, in order, one the font lacks not found");
		check(raster[2].width == 3
			&& raster[2].height == 8
			&& raster[2].offsetX == 1
			&& raster[2].offsetY == -8
			&& raster[2].advance == 4,
			"rasterized from bytes: a glyph's size, offsets, advance");
		check(raster[2].pixels.get(0) == 100 && raster[2].pixels.get(23) == 50, "rasterized from bytes: coverage as it is");
		check(metrics[0] == 6 && metrics[1] == -2 && metrics[2] == 0, "rasterized from bytes: the metrics");

		var bitmap:Array<helix.platform.RasterGlyph> = null;
		fonts.rasterizeBitmap(Bytes.ofString("font"), 4, [65, 66], (glyphs, _, _, _) -> bitmap = glyphs);
		pump();
		check(bitmap[1].pixels.get(0) == 255 && bitmap[1].pixels.get(7) == 0, "hard-edged from bytes: coverage under 80 is 0, the rest full");

		var distances = false;
		fonts.rasterizeDistanceField(Bytes.ofString("font"), 4, [65], (_, _, _, _) -> distances = true);
		check(rasterizer.sdf, "signed distances requested of the platform");
		pump();
		check(distances, "signed distances rasterized");

		var aborted = false;
		fonts.rasterize(Bytes.ofString("font"), 4, [65], (_, _, _, _) -> aborted = true, _ -> aborted = true)();
		pump();
		check(!aborted, "an aborted rasterize doesn't call back");

		var refused = "";
		fonts.rasterize(Bytes.ofString("junk"), 4, [65], (_, _, _, _) -> throw "rasterized what isn't a font", m -> refused = m);
		pump();
		check(refused == "not a font", "what isn't a font fails");

		// An opened font: delivered at a poll, then rasterized during each call, at any size, until closed.
		var opened = -1;
		fonts.openFont(Bytes.ofString("font"), font -> opened = font);
		check(opened == -1, "opened: not called back during the call");
		pump();
		check(opened > 0 && rasterizer.openFonts.indexOf(opened) >= 0, "opened at a poll");
		var now = fonts.rasterizeOpened(opened, 8, [65, 66]);
		check(now.glyphs.length == 2 && now.glyphs[1].height == 8 && now.ascent == 6 && !rasterizer.sdf, "an opened font rasterized during the call");
		check(fonts.rasterizeOpened(opened, 16, [65]).glyphs[0].height == 16, "and again at another size");
		var hardNow = fonts.rasterizeBitmapOpened(opened, 4, [65, 66]);
		check(hardNow.glyphs[1].pixels.get(0) == 255 && hardNow.glyphs[1].pixels.get(7) == 0, "an opened font hard-edged");
		fonts.rasterizeDistanceFieldOpened(opened, 4, [65]);
		check(rasterizer.sdf, "an opened font's signed distances requested of the platform");
		fonts.closeFont(opened);
		check(rasterizer.openFonts.indexOf(opened) < 0, "closed");
		var late = -1;
		fonts.openFont(Bytes.ofString("font"), font -> late = font)();
		pump();
		check(late == -1 && rasterizer.openFonts.length == 0, "an aborted open doesn't call back, and its font is closed");
		var notOpened = "";
		fonts.openFont(Bytes.ofString("junk"), _ -> throw "opened what isn't a font", m -> notOpened = m);
		pump();
		check(notOpened == "not a font", "what isn't a font isn't opened");

		var abortedLoad = false;
		fonts.load("ui.ttf", 4, [65], _ -> abortedLoad = true, _ -> abortedLoad = true)();
		pump();
		check(!abortedLoad, "an aborted load doesn't call back");

		var distance:helix.services.fonts.FontKind = Distance,
			fit:helix.services.screen.ScreenFit = KeepWidth;
		check('$distance $fit' == "Distance KeepWidth", "the enums print as their names: $distance $fit");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
