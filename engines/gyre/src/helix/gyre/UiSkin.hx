package helix.gyre;

import helix.services.images.Image;

/** Represents a nine-slice image a panel or a button is drawn with: its corners drawn at their size, its edges stretched along
	their length, and its middle stretched both ways.

	A button's skin contains its four states stacked from the top, each `cellHeight` pixels: normal, focused, pressed and disabled. */
@:structInit
extern class UiSkin {
	/** The image. */
	public final image:Image;

	/** The width of the left edge that isn't stretched, in the image's pixels. */
	public final left:Int;

	/** The height of the top edge that isn't stretched. */
	public final top:Int;

	/** The width of the right edge that isn't stretched. */
	public final right:Int;

	/** The height of the bottom edge that isn't stretched. */
	public final bottom:Int;

	/** The height of one state's cell, in the image's pixels, for a button's skin. Optional; the image's height by default, one cell
		used for every state. */
	@:optional public final cellHeight:Int;

	/** How many of a cell's last rows are transparent and aren't drawn, for a state drawn shorter than its cell. Optional, 0 by
		default. */
	@:optional public final cellPadding:Int;
}
