package helix.gyre.renderer;

import helix.services.fonts.FontData;

/** A TrueType font's glyphs at the size they are drawn at on the screen, as the text's draws read them: a font and a size selected, then
	each character's glyph. Extended by `SharpText`, which an application without a TrueType font doesn't link. */
@:noCompletion
@:allow(helix.gyre)
class SharpGlyphs {
	// The texture the glyphs are on, a square, and its side in texels. Its last texel is white, for a rectangle of a color
	// (`UiPass.fill`).
	var texture = 0;
	var side = 0;
	// The pixels of the pass a texel of the selected size is drawn across, 1 for a size rasterized as it is drawn.
	var texelPixels = 1.;

	function new() {}

	// Selects a font at the pixel height its lines are drawn at in the pass. Returns false for a font or a size without such glyphs.
	function select(font:FontData, pixels:Float):Bool
		return false;

	// The selected font's glyph for a character, or null until it is rasterized, before the next frame's passes.
	function find(codepoint:Int):Null<SharpGlyph>
		return null;
}
