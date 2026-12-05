package helix.gyre;

import helix.services.images.Image;

/** Represents a flat image in the world that always faces the camera: a health bar over a head, a marker.

	Its size is in world units and isn't changed by the camera's distance. Many sprites with the same image are drawn as one batch. */
extern class SpriteNode3D extends Node3D {
	/** Creates a sprite.

		@param image  Optional. The image; a white square when omitted, for bars drawn in a color.
		@param width  Optional. The width, in world units, 1 by default.
		@param height  Optional. The height, in world units, 1 by default. */
	function new(?image:Image, width:Float = 1, height:Float = 1);

	/** Gets or sets the image, or null for a white square. */
	var image:Image;

	/** Gets or sets the width, in world units. */
	var width:Float;

	/** Gets or sets the height, in world units. */
	var height:Float;

	/** Gets or sets the color the image is multiplied by, `0xAARRGGBB`. White by default. */
	var color:Int;

	/** Gets or sets the point of the sprite at the node's position, from 0 to 1 across its width, clamped. 0.5 by default. A bar that
		shrinks from its right has an anchor of 0. */
	var anchorX:Float;

	/** Gets or sets the point of the sprite at the node's position, from 0 to 1 up its height, clamped. 0.5 by default. */
	var anchorY:Float;

	/** Sets the part of the image drawn, for an image that contains several, in pixels from its top left.

		@param x  The region's left.
		@param y  The region's top.
		@param width  The region's width.
		@param height  The region's height. */
	function setRegion(x:Int, y:Int, width:Int, height:Int):Void;
}
