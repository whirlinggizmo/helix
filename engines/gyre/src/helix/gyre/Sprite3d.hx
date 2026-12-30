package helix.gyre;

import helix.geometry.Aabb3d;
import helix.gyre.renderer.SpriteDraws;
import helix.math.Matrix4;
import helix.services.images.ImageData;

/** Represents a flat image in the world that always faces the camera: a health bar over a head, a marker.

	Its size is in world units and isn't changed by the camera's distance. The node's scale multiplies it. Sprites are drawn after the
	opaque models, back to front with the surfaces blended by alpha, depth tested against the models without writing the depth. Sprites of
	one image next to each other in that order are drawn as one batch. */
class Sprite3d extends Node3d {
	/** Creates a sprite.

		@param imageHandle  Optional. The image's handle. A white square is drawn when omitted, which suits a bar drawn in a single color.
		@param width  Optional. The width, in world units. 1 by default.
		@param height  Optional. The height, in world units. 1 by default. */
	public function new(?imageHandle:ResourceHandle<ImageData>, width:Float = 1, height:Float = 1) {
		super();
		SpriteDraws.install();
		drawsSprite = true;
		this.width = width;
		this.height = height;
		if (imageHandle != null)
			this.imageHandle = imageHandle;
	}

	/** Gets or sets the image, or `ResourceHandle.none` for a white square. The sprite retains it. While the image loads, the sprite
		isn't drawn. After the image's load failed, the sprite is drawn solid magenta at its `width` and `height`, which aren't read from
		the image. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets the material the sprite is drawn with, or `ResourceHandle.none` for the engine's own, which is the default: the
		image unlit, multiplied by `tint`. A material shades the sprite by its values or its surface shader, as a model's surface facing
		the camera, and its texture, when it has one, is drawn whole in place of the image and its region. The sprite is drawn in the
		material's `blend`: `Opaque` with the opaque models, writing the depth, `Alpha` back to front, and `Add` with the added surfaces.
		The sprite retains it. */
	public var materialHandle(default, set):ResourceHandle<Material3d> = ResourceHandle.none;

	/** Gets or sets the width, in world units. */
	public var width:Float;

	/** Gets or sets the height, in world units. */
	public var height:Float;

	/** Gets or sets the tint, the color the image is multiplied by, `0xAARRGGBB`. White by default. */
	public var tint:Int = 0xffffffff;

	/** Gets or sets the anchor, the point of the sprite placed at the node's position, from 0 to 1 across its width, clamped. 0.5 by
		default. A bar that shrinks from its right has an anchor of 0. */
	public var anchorX(default, set):Float = .5;

	/** Gets or sets the anchor, the point of the sprite placed at the node's position, from 0 to 1 up its height, clamped. 0.5 by
		default. */
	public var anchorY(default, set):Float = .5;

	/** Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default. */
	public var regionX:Int = 0;

	/** Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default. */
	public var regionY:Int = 0;

	/** Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default. */
	public var regionWidth(get, set):Int;

	/** Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default. */
	public var regionHeight(get, set):Int;

	/** Sets all four values of the region at once, for an image that contains several.

		@param x  The region's left, in the image's pixels.
		@param y  The region's top.
		@param width  The region's width.
		@param height  The region's height. */
	public function setRegion(x:Int, y:Int, width:Int, height:Int):Void {
		regionX = x;
		regionY = y;
		regionColumns = width;
		regionRows = height;
	}

	// The region's width and height as set, -1 for the image's own.
	var regionColumns = -1;
	var regionRows = -1;

	function get_regionWidth():Int {
		if (regionColumns >= 0)
			return regionColumns;
		var image = imageHandle.resource;
		return image != null ? image.width : 0;
	}

	function get_regionHeight():Int {
		if (regionRows >= 0)
			return regionRows;
		var image = imageHandle.resource;
		return image != null ? image.height : 0;
	}

	function set_regionWidth(value:Int):Int
		return regionColumns = value;

	function set_regionHeight(value:Int):Int
		return regionRows = value;

	function set_anchorX(value:Float):Float
		return anchorX = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_anchorY(value:Float):Float
		return anchorY = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		Resources.endObjectUse(old);
		return value;
	}

	function set_materialHandle(value:ResourceHandle<Material3d>):ResourceHandle<Material3d> {
		if (refused("materialHandle") || value.toInt() == materialHandle.toInt())
			return materialHandle;
		if (value != ResourceHandle.none)
			helix.gyre.renderer.SpriteMaterials.install();
		Resources.beginObjectUse(value);
		var old = materialHandle;
		materialHandle = value;
		Resources.endObjectUse(old);
		return value;
	}

	// The sprite's uses of its image and its material ended with the sprite. The material's is ended without its setter, so a sprite
	// without a material doesn't link the sprites drawn with one.
	override function disposeTree():Void {
		super.disposeTree();
		imageHandle = ResourceHandle.none;
		Resources.endObjectUse(materialHandle);
		@:bypassAccessor materialHandle = ResourceHandle.none;
	}

	override function testRay(world:Matrix4):Void
		helix.gyre.renderer.Pick3d.testSprite(this, world);

	// The box around the sphere the sprite reaches in any facing, added to the subtree's.
	override function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		super.addBounds(world, box, depth);
		var radius = SpriteDraws.sides(this, world);
		box.expand(world.m12 - radius, world.m13 - radius, world.m14 - radius);
		box.expand(world.m12 + radius, world.m13 + radius, world.m14 + radius);
		return true;
	}

	override function needShaders(renderer:helix.gyre.renderer.Renderer, need:helix.gyre.renderer.LayerNeeds):Void
		helix.gyre.renderer.SpriteDraws.needSprite(renderer, this, need);
}
