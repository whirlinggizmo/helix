package helix.gyre;

import haxe.io.Bytes;
import helix.formats.bmfont.BmFontFile;
import helix.formats.text.Utf8Text;
import helix.services.assets.Assets;
import helix.services.fonts.FontData;
import helix.services.fonts.FontKind;
import helix.services.fonts.Glyph;
import helix.services.images.ImageData;
import helix.services.images.Images;

/** Reads a BMFont's .fnt and its pages into a `FontData`, through the assets and the images alone, so a baked font doesn't link the
	services' `Fonts` or the platform's rasterizer. Cribbed from `Fonts.loadBmFont` (DECISIONS 97): it moves into a shared library once
	a second engine requires it. */
@:noCompletion
@:allow(helix.gyre)
class BmFontReader {
	// Reads the .fnt, then decodes its pages and stacks them onto one atlas. Returns the abort, after which the callbacks aren't called.
	static function load(assets:Assets, images:Images, path:String, delivered:FontData->Void, failed:String->Void):Void->Void {
		var aborted = false, finished = false, aborts:Array<Void->Void> = [];
		var report = (message:String) -> {
			if (aborted || finished)
				return;
			finished = true;
			for (abort in aborts)
				abort();
			failed(message);
		};
		aborts.push(assets.read(path, bytes -> {
			if (aborted)
				return;
			// Replacing, not refusing: a face name in a system's 8-bit encoding needn't refuse the font, and a binary BMFont file
			// still starts "BMF", which the reader names.
			var file = try BmFontFile.read(Utf8Text.decodeReplacing(bytes), path) catch (e:String) {
				report('$path: $e');
				return;
			}
			var kind = try kindOf(file) catch (e:String) {
				report('$path: $e');
				return;
			}
			if (file.pages.length == 0) {
				report('$path: a BMFont without a page');
				return;
			}
			var pages:Array<Null<ImageData>> = [for (_ in file.pages) null],
				left = file.pages.length;
			for (i in 0...file.pages.length)
				aborts.push(images.load(file.pages[i].path, image -> {
					pages[i] = image;
					if (--left == 0 && !aborted && !finished) {
						finished = true;
						delivered(stacked(file, kind, pages));
					}
				}, report));
		}, report));
		return () -> {
			aborted = true;
			for (abort in aborts)
				abort();
		};
	}

	// A BMFont's pages stacked onto one atlas, top to bottom, and its characters as glyphs on it. A page that is gray and opaque
	// everywhere is coverage, so it becomes white with the gray as alpha.
	static function stacked(file:BmFontFile, kind:FontKind, pages:Array<Null<ImageData>>):FontData {
		var width = file.scaleWidth, pageHeight = file.scaleHeight;
		for (page in pages)
			if (page.width > width)
				width = page.width;
		var height = pageHeight * pages.length,
			pixels = Bytes.alloc(width * height * 4);
		for (p in 0...pages.length) {
			var page = pages[p], gray = isGray(page);
			for (y in 0...page.height)
				for (x in 0...page.width) {
					if (p * pageHeight + y >= height)
						continue;
					var from = (y * page.width + x) * 4,
						to = ((p * pageHeight + y) * width + x) * 4;
					if (gray) {
						pixels.set(to, 255);
						pixels.set(to + 1, 255);
						pixels.set(to + 2, 255);
						pixels.set(to + 3, page.pixels.get(from));
					} else
						pixels.blit(to, page.pixels, from, 4);
				}
		}
		var glyphs = [
			for (c in file.chars)
				new Glyph(c.id, c.x, c.y + pageHeight * c.page, c.width, c.height, c.xOffset, c.yOffset - file.base, c.xAdvance)
		];
		var notdef:Null<Glyph> = null;
		for (g in glyphs)
			if (g.codepoint == -1)
				notdef = g;
		// The .fnt's pairs as they are: a BmFontKerning has a Kerning's fields, its amount a whole number of pixels.
		return new FontData(kind, file.lineHeight, file.base, file.base - file.lineHeight, 0, new ImageData(file.pages[0].path, width, height, pixels),
			glyphs, cast file.kernings, notdef);
	}

	// What a BMFont's glyphs contain: coverage, or signed distances (msdf-bmfont-xml's sdf) at FontKind.Distance's 64 a texel, a range
	// of 4. Throws for a distance field that isn't a Distance font's.
	static function kindOf(file:BmFontFile):FontKind {
		if (file.fieldType == "")
			return Coverage;
		if (file.fieldType != "sdf")
			throw 'a distance field of type ${file.fieldType}, which isn\'t read: only sdf, signed distances in one channel, is read';
		if (file.distanceRange != 4)
			throw 'an sdf distance range of ${file.distanceRange} pixels, where a Distance font\'s is 4 (FontKind.Distance)';
		return Distance;
	}

	// Whether an image is coverage drawn in gray: opaque everywhere, and gray everywhere.
	static function isGray(image:ImageData):Bool {
		var p = image.pixels;
		for (i in 0...image.width * image.height)
			if (p.get(i * 4 + 3) != 255 || p.get(i * 4) != p.get(i * 4 + 1) || p.get(i * 4) != p.get(i * 4 + 2))
				return false;
		return true;
	}
}
