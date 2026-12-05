package helix.render;

import helix.log.Log;
import helix.math.Vector2;
import helix.services.fonts.FontData;
import helix.services.fonts.Glyph;

/** Represents a font ready to draw: helix-services' `FontData` with its atlas on the GPU.

	`Renderer.createFont` creates one, from a font helix-services' `Fonts` created; `Batch2d.drawText`,
	`Batch3d.drawText` and `TextLayout` use it; the application frees its atlas with `dispose`. A size is measured as the font's is, from its
	ascent to its descent; a font drawn at another size is scaled. Each batch's default shader draws a coverage atlas's alpha as it is
	stored, and a distance-field atlas's (helix-services' `FontData.kind` Distance) as a sharp edge at any size; a hard-edged font's atlas
	(Bitmap) is sampled nearest. An application's shader receives the kind as `fontKind`. Pairs of characters are kerned as the font's
	`FontData.kernings` specify them, unless a draw's `kerned` is false.

	A character the font lacks is drawn, and measured, as the font's `?`, or else as its .notdef (`FontData.notdef`), and skipped when it
	doesn't have either, as raylib draws one; the first time each such character is met in a font, a warning is logged (helix-log, tag
	"render"). A control character the font lacks (a tab, a carriage return) is skipped, unwarned. */
class GpuFont {
	/** Gets the font: its metrics and glyphs. */
	public final font:FontData;

	/** Gets its atlas, as a texture: white, each glyph's coverage or distance as alpha. */
	public final atlas:Texture2d;

	// The characters the font lacks that have been warned of.
	var warned:Null<Map<Int, Bool>> = null;

	@:allow(helix.render)
	function new(font:FontData, atlas:Texture2d) {
		this.font = font;
		this.atlas = atlas;
	}

	/** Gets the distance from one line's top to the next's at the font's size: its ascent, descent and line gap. */
	public var lineHeight(get, never):Float;

	function get_lineHeight():Float {
		return font.ascent - font.descent + font.lineGap;
	}

	/** Returns the size of text drawn on one line per line break, as `Batch2d.drawText` draws it.

		@param text  The text.
		@param size  Optional. The size it is drawn at; the font's own when omitted.
		@param letterSpacing  Optional. Space added after each character, as `drawText` adds it; defaults to 0.
		@param kerned  Optional. Whether pairs of characters are kerned as the font specifies them, as `drawText`'s `kerned`; defaults to true.
		@param out  Optional. Set to the size; a new vector when omitted.
		@return  The width of its widest line as x, and its lines' height as y, in the units it is drawn in. */
	public function measureText(text:String, ?size:Float, letterSpacing = 0., kerned = true, ?out:Vector2):Vector2 {
		if (out == null)
			out = new Vector2();
		var scale = scaleOf(size), widest = 0., lines = 0;
		for (line in text.split("\n")) {
			widest = Math.max(widest, widthOf(codes(line), scale, letterSpacing, kerned));
			lines++;
		}
		return out.set(widest, heightOf(lines, scale, 1));
	}

	/** Frees the atlas on the GPU, after the frame being recorded when it contains a draw of it. A second call doesn't do anything. */
	public function dispose():Void {
		if (atlas.disposed)
			return;
		atlas.dispose();
		if (atlas.renderer != null)
			atlas.renderer.forget(this);
	}

	// The scale a size draws at: the size over the font's own.

	@:allow(helix.render)
	function scaleOf(size:Null<Float>):Float
		return size == null || font.size <= 0 ? 1 : size / font.size;

	// A string's characters.

	@:allow(helix.render)
	static function codes(text:String):Array<Int>
		return [for (c in new haxe.iterators.StringIteratorUnicode(text)) c];

	// The glyph a character is drawn with: its own; for one the font lacks its '?', else its .notdef, warned of once; null when there
	// isn't one, and for a control character it lacks.

	@:allow(helix.render)
	function glyphFor(code:Int):Null<Glyph> {
		var g = font.getGlyph(code);
		if (g != null || code < 0x20 || (code >= 0x7F && code < 0xA0))
			return g;
		var stand = font.getGlyph("?".code), drawn = '"?"';
		if (stand == null) {
			stand = font.notdef;
			drawn = stand == null ? "nothing" : "its .notdef";
		}
		if (warned == null)
			warned = [];
		if (!warned.exists(code)) {
			warned.set(code, true);
			var named = font.atlas.path == "" ? "a font" : font.atlas.path;
			Log.warn('$named lacks U+${StringTools.hex(code, 4)} ("${String.fromCharCode(code)}"), drawn as $drawn', "render");
		}
		return stand;
	}

	// The width of characters on one line at a scale: each one's advance and the spacing after it but the last, and each pair's kerning
	// where kerned; one the font lacks as its stand-in (glyphFor).

	@:allow(helix.render)
	function widthOf(line:Array<Int>, scale:Float, spacing:Float, kerned:Bool, from = 0, ?to:Int):Float {
		var end = to == null ? line.length : to, width = 0., last:Null<Glyph> = null;
		for (i in from...end) {
			var g = glyphFor(line[i]);
			if (g == null)
				continue;
			if (kerned && last != null)
				width += font.getKerning(last.codepoint, g.codepoint) * scale;
			width += g.advance * scale + spacing;
			last = g;
		}
		return last != null ? width - spacing : 0;
	}

	// The height of lines: one line's ascent to descent, and a line height times the spacing for each after it.

	@:allow(helix.render)
	function heightOf(lines:Int, scale:Float, spacing:Float):Float
		return lines <= 0 ? 0 : ((lines - 1) * lineHeight * spacing + font.ascent - font.descent) * scale;
}
