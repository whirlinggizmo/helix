package helix.gyre;

import helix.services.fonts.FontData;

/** Represents one or more lines of text. Its size follows its text, unless `wrapWidth` is set. */
extern class UiLabel extends UiNode {
	/** Creates a label.

		@param text  The text.
		@param fontHandle  Optional. The font's handle, from `Resources.loadFontData`. A built-in font at 20 design pixels is used when omitted. */
	function new(text:String, ?fontHandle:ResourceHandle<FontData>);

	/** Gets or sets the text. A new line is started at each line break. */
	var text:String;

	/** Gets or sets the font. */
	var fontHandle:ResourceHandle<FontData>;

	/** Gets or sets the text's color, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the width that text is wrapped at, in design pixels. 0 by default. At 0, text isn't wrapped. */
	var wrapWidth:Float;

	/** Gets or sets where each line is placed across the label's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the
		right. 0 by default. */
	var alignment:Float;
}
