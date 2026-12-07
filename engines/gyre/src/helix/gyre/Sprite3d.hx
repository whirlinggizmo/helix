package helix.gyre;

import helix.services.images.ImageData;

/** Represents a flat image in the world that always faces the camera: a health bar over a head, a marker.

	Its size is in world units and isn't changed by the camera's distance. Sprites with the same image are drawn as one batch. */
extern class Sprite3d extends Node3d {
	/** Creates a sprite.

		@param imageHandle  Optional. The image's handle. A white square is drawn when omitted, which suits a bar drawn in a single color.
		@param width  Optional. The width, in world units. 1 by default.
		@param height  Optional. The height, in world units. 1 by default. */
	function new(?imageHandle:ResourceHandle<ImageData>, width:Float = 1, height:Float = 1);

	/** Gets or sets the image, or `ResourceHandle.none` for a white square. The sprite retains it. While the image loads, the sprite
		isn't drawn. After the image's load failed, the sprite is drawn solid magenta. */
	var imageHandle:ResourceHandle<ImageData>;

	/** Gets or sets the material the sprite is drawn with, or `ResourceHandle.none` for the engine's own, which is the default: the
		image unlit, multiplied by `color`. A material shades the sprite by its values or its surface shader, and its texture, when it has
		one, is drawn in place of the image. The sprite retains it. */
	var materialHandle:ResourceHandle<Material3d>;

	/** Gets or sets the width, in world units. */
	var width:Float;

	/** Gets or sets the height, in world units. */
	var height:Float;

	/** Gets or sets the color the image is multiplied by, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the point of the sprite placed at the node's position, from 0 to 1 across its width, clamped. 0.5 by default.
		A bar that shrinks from its right has an anchor of 0. */
	var anchorX:Float;

	/** Gets or sets the point of the sprite placed at the node's position, from 0 to 1 up its height, clamped. 0.5 by default. */
	var anchorY:Float;

	/** Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default. */
	var regionX:Int;

	/** Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default. */
	var regionY:Int;

	/** Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default. */
	var regionWidth:Int;

	/** Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default. */
	var regionHeight:Int;

	/** Sets all four values of the region at once, for an image that contains several.

		@param x  The region's left, in the image's pixels.
		@param y  The region's top.
		@param width  The region's width.
		@param height  The region's height. */
	function setRegion(x:Int, y:Int, width:Int, height:Int):Void;
}
