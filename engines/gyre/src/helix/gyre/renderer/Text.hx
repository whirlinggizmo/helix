package helix.gyre.renderer;

import helix.log.Log;
import helix.platform.Sampling;
import helix.services.fonts.FontData;
import helix.services.fonts.FontKind;
import helix.services.fonts.Glyph;

/** Text's glyphs drawn as quads of the UI's batch: a line of characters in a font at a scale, each pair kerned, a character the font lacks
	drawn as its `?`, or else as its .notdef, and skipped when it doesn't have either. Cribbed from helix-render's `GpuFont`. A hard-edged
	font (`FontKind.Bitmap`, the built-in font) is sampled nearest, a coverage font linearly, and a distance-field font through the
	distance-field program. A TrueType font's glyphs are drawn as rasterized at their size on the screen, each on whole pixels
	(`SharpGlyphs`), or from the font's atlas until they are. */
@:noCompletion
@:allow(helix.gyre)
class Text {
	// The scale the built-in font is drawn at: 20 design pixels, twice its 10.
	static inline final BUILT_IN_SCALE = 2;

	// The characters each font lacks that have been warned of. Without an initial value, as hxcpp resets a static's initial value after
	// the __init__s.
	static var warned:Null<haxe.ds.ObjectMap<FontData, Map<Int, Bool>>>;

	// A string's characters.
	static function codes(text:String):Array<Int>
		return [for (c in new haxe.iterators.StringIteratorUnicode(text)) c];

	// The distance from one line's top to the next's at a scale: the font's ascent, descent and line gap.
	static function lineHeight(font:FontData, scale:Float):Float
		return (font.ascent - font.descent + font.lineGap) * scale;

	// The height of lines: one line's ascent to descent, and a line height for each after it.
	static function heightOf(font:FontData, lines:Int, scale:Float):Float
		return lines <= 0 ? 0 : (lines - 1) * lineHeight(font, scale) + (font.ascent - font.descent) * scale;

	// The glyph a character is drawn with: its own; for one the font lacks its '?', else its .notdef, warned of once; null when there
	// isn't one, and for a control character it lacks.
	static function glyphFor(font:FontData, code:Int):Null<Glyph> {
		var g = font.getGlyph(code);
		if (g != null || code < 0x20 || (code >= 0x7F && code < 0xA0))
			return g;
		var stand = font.getGlyph("?".code), drawn = '"?"';
		if (stand == null) {
			stand = font.notdef;
			drawn = stand == null ? "skipped" : "its .notdef";
		}
		if (warned == null)
			warned = new haxe.ds.ObjectMap();
		var seen = warned.get(font);
		if (seen == null)
			warned.set(font, seen = new Map());
		if (!seen.exists(code)) {
			seen.set(code, true);
			var named = font.atlas.path == "" ? "a font" : font.atlas.path;
			Log.warn('$named lacks U+${StringTools.hex(code, 4)} ("${String.fromCharCode(code)}"), drawn as $drawn', "gyre");
		}
		return stand;
	}

	// The width of characters on one line at a scale, from `from` to `to`: each one's advance, and each pair's kerning; one the font lacks
	// as its stand-in (glyphFor).
	static function widthOf(font:FontData, line:Array<Int>, from:Int, to:Int, scale:Float):Float {
		var width = 0., last:Null<Glyph> = null;
		for (i in from...to) {
			var g = glyphFor(font, line[i]);
			if (g == null)
				continue;
			if (last != null)
				width += font.getKerning(last.codepoint, g.codepoint) * scale;
			width += g.advance * scale;
			last = g;
		}
		return width;
	}

	// Draws a line's characters from `from` to `to`, its top left at left and top in design pixels, its glyphs at the font's size times
	// scale, multiplied by a color with its alpha multiplied by opacity. key is the font's handle, or `GpuFonts.BUILT_IN`.
	static function drawLine(renderer:Renderer, font:FontData, key:Int, line:Array<Int>, from:Int, to:Int, left:Float, top:Float, scale:Float, color:Int,
			opacity:Float):Void {
		var quads = renderer.useQuads();
		var texture = renderer.useFonts().texture(key, font);
		var sampling = font.kind == FontKind.Bitmap ? Sampling.NEAREST : Sampling.LINEAR,
			distance = font.kind == FontKind.Distance;
		var atlasWidth = font.atlas.width, atlasHeight = font.atlas.height;
		var baseline = top + font.ascent * scale, pen = left, last:Null<Glyph> = null;
		var sharp = renderer.sharpGlyphs, unit = 0.;
		if (sharp != null) {
			var pixels = quads.measureView(renderer);
			if (pixels > 0 && sharp.select(font, font.size * scale * pixels))
				unit = sharp.texelPixels / pixels;
		}
		for (i in from...to) {
			var g = glyphFor(font, line[i]);
			if (g == null)
				continue;
			if (last != null)
				pen += font.getKerning(last.codepoint, g.codepoint) * scale;
			var s = unit > 0 ? sharp.find(g.codepoint) : null;
			if (s != null) {
				if (s.width > 0) {
					var x0 = quads.snapX(pen + s.offsetX * unit),
						y0 = quads.snapY(baseline + s.offsetY * unit),
						side = sharp.side;
					quads.add(sharp.texture, Sampling.LINEAR, x0, y0, x0 + s.width * unit, y0 + s.height * unit, s.x / side, s.y / side,
						(s.x + s.width) / side, (s.y + s.height) / side, color, opacity, false);
				}
			} else if (g.width > 0 && g.height > 0) {
				var x0 = pen + g.offsetX * scale,
					y0 = baseline + g.offsetY * scale;
				quads.add(texture, sampling, x0, y0, x0 + g.width * scale, y0 + g.height * scale, g.x / atlasWidth, g.y / atlasHeight,
					(g.x + g.width) / atlasWidth, (g.y + g.height) / atlasHeight, color, opacity, distance);
			}
			pen += g.advance * scale;
			last = g;
		}
	}
}
