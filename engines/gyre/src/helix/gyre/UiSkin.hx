package helix.gyre;

import helix.services.images.Image;

/** Represents a nine-slice image that a panel or a button is drawn with. Its corners are drawn at their size, its edges are
	stretched along their length, and its middle is stretched both ways.

	A button's skin contains its four states stacked from the top, each `cellHeight` pixels: normal, focused, pressed and disabled. */
@:structInit
extern class UiSkin {
	/** The image. */
	public final image:Image;

	/** The width of the left edge that isn't stretched, in the image's pixels. */
	public final left:Int;

	/** The height of the top edge that isn't stretched, in the image's pixels. */
	public final top:Int;

	/** The width of the right edge that isn't stretched, in the image's pixels. */
	public final right:Int;

	/** The height of the bottom edge that isn't stretched, in the image's pixels. */
	public final bottom:Int;

	/** The height of one state's cell, in the image's pixels, for a button's skin. Optional. The image's height by default, with which
		one cell is used for every state. */
	@:optional public final cellHeight:Int;

	/** The count of a cell's last rows that are transparent and aren't drawn, for a state drawn shorter than its cell. Optional. 0 by
		default. */
	@:optional public final cellPadding:Int;
}
