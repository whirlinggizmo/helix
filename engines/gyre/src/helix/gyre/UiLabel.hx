package helix.gyre;

import helix.services.fonts.Font2D;

/** Represents a line or lines of text. Its size follows its text, unless `wrapWidth` is set. */
extern class UiLabel extends UiNode {
	/** Creates a label.

		@param text  The text.
		@param font  Optional. The font, from `Loader.loadFont`; a built-in font at 16 pixels when omitted. */
	function new(text:String, ?font:Font2D);

	/** Gets or sets the text. A line break starts a new line. */
	var text:String;

	/** Gets or sets the font. */
	var font:Font2D;

	/** Gets or sets the text's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the width text is wrapped at, in design pixels, or 0 for lines as long as their text. 0 by default. */
	var wrapWidth:Float;

	/** Gets or sets how each line is placed across the label's width: 0 at the left, 0.5 centered, 1 at the right, clamped. 0 by
		default. */
	var alignment:Float;
}
