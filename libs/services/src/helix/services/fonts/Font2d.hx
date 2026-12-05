package helix.services.fonts;

import helix.services.images.Image;

/** Represents a font: its kind, its metrics, its glyphs, the atlas they are drawn from, and its kerning pairs.

	`Fonts` creates one from a font file, or from glyph images (`Fonts.packFont`). An application or an engine layer that has a font's
	atlas and glyphs of its own (raylib's default font) constructs one. */
class Font2d {
	/** Gets what its glyphs contain: coverage, hard-edged coverage, or signed distances, as it was created. */
	public final kind:FontKind;

	/** Gets the size it was created at: the pixel height of a line from its ascent to its descent. */
	public final size:Float;

	/** Gets how far the tallest glyphs rise above the baseline, in pixels. */
	public final ascent:Float;

	/** Gets how far the lowest glyphs fall below it, in pixels, negative. */
	public final descent:Float;

	/** Gets the space a line reserves below its descent before the next line's ascent, in pixels. */
	public final lineGap:Float;

	/** Gets the atlas: white, each glyph's coverage (or distance) as alpha, rows top to bottom. */
	public final atlas:Image;

	/** Gets the glyphs, in the order their characters were requested; a character the font lacks doesn't have one. */
	public final glyphs:Array<Glyph2d>;

	/** Gets the glyph the font draws for a character it lacks, its .notdef: a BMFont's invalid-character glyph (character -1, also among
		`glyphs`); null when the font doesn't have one, as a TrueType font loaded by `Fonts.load` doesn't. */
	public final notdef:Null<Glyph2d>;

	/** Gets the kerning pairs: a TrueType font's between the characters it was created with, from its `GPOS` pair adjustments or else
		its `kern` table; a BMFont's from its .fnt. Empty for a font without any. */
	public var kernings(get, never):Array<Kerning2d>;

	final byCodepoint = new Map<Int, Glyph2d>();
	var pairs:Null<Array<Kerning2d>>;
	var bySecond:Null<Map<Int, Map<Int, Float>>>;

	/** Creates a font from its atlas and its glyphs' places on it.

		@param kind  What its glyphs contain.
		@param size  The pixel height of a line from its ascent to its descent.
		@param ascent  How far the tallest glyphs rise above the baseline, in pixels.
		@param descent  How far the lowest fall below it, in pixels, negative.
		@param lineGap  The space between one line's descent and the next line's ascent, in pixels.
		@param atlas  The atlas: white, each glyph's coverage or distance as alpha.
		@param glyphs  The glyphs, each its place on the atlas.
		@param kernings  Optional. The kerning pairs; the font doesn't have any when omitted.
		@param notdef  Optional. The glyph drawn for a character the font lacks, also among `glyphs`; the font doesn't have
			one when omitted. */
	public function new(kind:FontKind, size:Float, ascent:Float, descent:Float, lineGap:Float, atlas:Image, glyphs:Array<Glyph2d>, ?kernings:Array<Kerning2d>,
			?notdef:Glyph2d) {
		this.kind = kind;
		this.size = size;
		this.ascent = ascent;
		this.descent = descent;
		this.lineGap = lineGap;
		this.atlas = atlas;
		this.glyphs = glyphs;
		this.notdef = notdef;
		pairs = kernings;
		for (glyph in glyphs)
			byCodepoint.set(glyph.codepoint, glyph);
	}

	function get_kernings():Array<Kerning2d> {
		if (pairs == null)
			pairs = [];
		return pairs;
	}

	/** Returns a character's glyph.

		@param codepoint  The character.
		@return  Its glyph, or null when the font doesn't have one. */
	public function getGlyph(codepoint:Int):Null<Glyph2d>
		return byCodepoint.get(codepoint);

	/** Returns how far the pen moves between two characters beyond the first's advance, from `kernings`.

		@param first  The first character.
		@param second  The character following it.
		@return  The amount, in pixels at the font's size: negative to close up, 0 for a pair the font doesn't kern. */
	public function getKerning(first:Int, second:Int):Float {
		if (bySecond == null) {
			bySecond = [];
			for (k in kernings) {
				var row = bySecond.get(k.first);
				if (row == null)
					bySecond.set(k.first, row = []);
				row.set(k.second, k.amount);
			}
		}
		var row = bySecond.get(first);
		if (row == null)
			return 0;
		var amount = row.get(second);
		return amount == null ? 0 : amount;
	}
}
