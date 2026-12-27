package helix.gyre.renderer;

/** A glyph rasterized at a size: its place on the glyphs' texture, its size there and its place from the pen, in its own pixels. */
@:noCompletion
@:allow(helix.gyre)
class SharpGlyph {
	var x = 0;
	var y = 0;
	var width = 0;
	var height = 0;
	var offsetX = 0.;
	var offsetY = 0.;
	// Its coverage, a byte a texel, retained so the glyphs are placed again on a larger texture or after a lost context.
	var coverage:Null<haxe.io.Bytes> = null;
	// Whether it is on the texture, or doesn't have anything to draw.
	var ready = false;
	// The last frame that drew it.
	var drawnFrame = 0;

	function new() {}
}
