package helix.gyre;

import helix.services.images.ImageData;

/** Represents a nine-slice image that a panel or a button is drawn with. Its corners are drawn at their size, its edges are
	stretched along their length, and its middle is stretched both ways.

	A button's skin contains its four states stacked from the top, each `cellHeight` pixels tall: normal, focused, pressed and
	disabled. */
@:structInit
class UiSkin {
	/** The image. */
	public final imageHandle:ResourceHandle<ImageData>;

	/** The width of the left edge that isn't stretched, in the image's pixels. */
	public final left:Int;

	/** The height of the top edge that isn't stretched, in the image's pixels. */
	public final top:Int;

	/** The width of the right edge that isn't stretched, in the image's pixels. */
	public final right:Int;

	/** The height of the bottom edge that isn't stretched, in the image's pixels. */
	public final bottom:Int;

	/** The height of one state's cell, in the image's pixels, for a button's skin. Optional. 0 by default, which is the image's
		height, and the one cell is used for every state. */
	public final cellHeight:Int = 0;

	/** The count of transparent rows at the bottom of each state's cell, which aren't drawn, in the states' order. A pressed state
		drawn 4 rows shorter than its cell is `[0, 0, 4, 0]`. Optional. Null by default, which is 0 for every state. */
	public final cellPaddings:Array<Int> = null;
}
