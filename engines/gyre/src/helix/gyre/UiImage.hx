package helix.gyre;

import helix.services.images.ImageData;

/** Represents an image, or a region of one, stretched to the node's size: an icon, a portrait. */
extern class UiImage extends UiNode {
	/** Creates a node drawing an image at the image's size.

		@param imageHandle  The image's handle. */
	function new(imageHandle:ResourceHandle<ImageData>);

	/** Gets or sets the image. */
	var imageHandle:ResourceHandle<ImageData>;

	/** Gets or sets the color the image is multiplied by, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default. */
	var regionX:Int;

	/** Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default. */
	var regionY:Int;

	/** Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default. */
	var regionWidth:Int;

	/** Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default. */
	var regionHeight:Int;

	/** Sets all four values of the region at once. The node's size remains unchanged.

		@param x  The region's left, in the image's pixels.
		@param y  The region's top.
		@param width  The region's width.
		@param height  The region's height. */
	function setRegion(x:Int, y:Int, width:Int, height:Int):Void;

	/** Sets the region of the image drawn to one cell of a grid of equal cells, for an icon in an atlas. The node's size remains
		unchanged.

		@param cellIndex  The cell's index, counted from the top left along each row.
		@param cellWidth  A cell's width, in the image's pixels.
		@param cellHeight  A cell's height, in the image's pixels. */
	function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void;
}
