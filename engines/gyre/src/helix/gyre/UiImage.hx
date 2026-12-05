package helix.gyre;

import helix.services.images.Image;

/** Represents an image, or a part of one, stretched to the node's size: an icon, a portrait. */
extern class UiImage extends UiNode {
	/** Creates a node drawing an image at its size.

		@param image  The image. */
	function new(image:Image);

	/** Gets or sets the image. */
	var image:Image;

	/** Gets or sets the color the image is multiplied by, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Sets the part of the image drawn, in pixels from its top left. The node's size is left as it is.

		@param x  The region's left.
		@param y  The region's top.
		@param width  The region's width.
		@param height  The region's height. */
	function setRegion(x:Int, y:Int, width:Int, height:Int):Void;

	/** Sets the part of the image drawn to one cell of a grid of equal cells, for an icon in an atlas.

		@param cellIndex  The cell's index, counted from the top left along each row.
		@param cellWidth  A cell's width, in the image's pixels.
		@param cellHeight  A cell's height. */
	function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void;
}
