package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.GpuImages;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Walk2d;
import helix.math.Matrix3;
import helix.services.images.ImageData;

/** Represents an image, or a region of one, in a 2D layer: a ship, a tree, a coin.

	Its size is in the layer's units, the region's size in pixels unless set, and the node's scale multiplies it. The sprite is placed
	at its anchor and turns about it. Sprites of one image and one blend, next to each other in the draw order, are drawn in one draw,
	and a sprite outside the camera's view isn't drawn.

	The sprite uses its image's resource while the image is assigned, and the use ends when the sprite is disposed. While its image
	loads, the sprite isn't drawn. After the image's load failed, the sprite is drawn solid magenta, 32 by 32 units when its size is read
	from the image, as a `UiImage` is. */
class Sprite2d extends Node2d {
	/** Creates a sprite.

		@param imageHandle  Optional. The image's handle. Without an image, a white rectangle of `width` by `height` is drawn, multiplied
			by `tint`. */
	public function new(?imageHandle:ResourceHandle<ImageData>) {
		super();
		drawsQuad = true;
		if (imageHandle != null)
			this.imageHandle = imageHandle;
	}

	/** Gets or sets the image, or `ResourceHandle.none` for a white rectangle. The sprite retains it. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets the drawn width, in the layer's units. 0, the default, is the region's width in pixels. A negative value is clamped to
		0. */
	public var width(default, set):Float = 0;

	/** Gets or sets the drawn height, in the layer's units. 0, the default, is the region's height in pixels. A negative value is clamped
		to 0. */
	public var height(default, set):Float = 0;

	/** Gets or sets the tint, the color the image is multiplied by, `0xAARRGGBB`. White by default, which draws the image unchanged. */
	public var tint:Int = 0xffffffff;

	/** Gets or sets the anchor, the point of the sprite placed at the node's position and turned about, from 0 to 1 across its width,
		clamped. 0.5 by default, the middle. 0 is the left edge. */
	public var anchorX(default, set):Float = .5;

	/** Gets or sets the anchor, the point of the sprite placed at the node's position and turned about, from 0 to 1 down its height,
		clamped. 0.5 by default, the middle. 0 is the top edge. */
	public var anchorY(default, set):Float = .5;

	/** Gets or sets a value indicating whether the image is drawn mirrored left to right, about the sprite's middle. False by default. The
		anchor isn't mirrored. */
	public var flipX:Bool = false;

	/** Gets or sets a value indicating whether the image is drawn mirrored top to bottom, about the sprite's middle. False by default. The
		anchor isn't mirrored. */
	public var flipY:Bool = false;

	/** Gets or sets how the sprite is combined with what's drawn before it. `Alpha` by default. */
	public var blend:BlendMode = Alpha;

	/** Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default. */
	public var regionX(get, set):Int;

	/** Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default. */
	public var regionY(get, set):Int;

	/** Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default, and 0 while the image
		loads. */
	public var regionWidth(get, set):Int;

	/** Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default, and 0 while the
		image loads. */
	public var regionHeight(get, set):Int;

	/** Sets all four values of the region at once, for an image that contains several.

		@param x  The region's left, in the image's pixels.
		@param y  The region's top.
		@param width  The region's width.
		@param height  The region's height. */
	public function setRegion(x:Int, y:Int, width:Int, height:Int):Void {
		drawnVersion = -1;
		cellIndex = -1;
		regionLeft = x;
		regionTop = y;
		regionColumns = width;
		regionRows = height;
	}

	/** Sets the region of the image drawn to one cell of a grid of equal cells, for a frame of a sprite sheet.

		@param cellIndex  The cell's index, counted from the top left along each row. A negative index is clamped to 0.
		@param cellWidth  A cell's width, in the image's pixels.
		@param cellHeight  A cell's height, in the image's pixels. */
	public function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void {
		drawnVersion = -1;
		this.cellIndex = cellIndex < 0 ? 0 : cellIndex;
		this.cellWidth = cellWidth;
		this.cellHeight = cellHeight;
	}

	// A sprite's width and height while its image's load failed and its size is read from the image, in the layer's units.
	static inline final FAILED_SIZE = 32;

	// The region set, its width and height -1 for the image's own.
	var regionLeft = 0;
	var regionTop = 0;
	var regionColumns = -1;
	var regionRows = -1;
	// The cell of setCell, -1 when the region was set otherwise. A cell's place is read from the image's width once the image is ready.
	var cellIndex = -1;
	var cellWidth = 0;
	var cellHeight = 0;
	// The texture last drawn, its region in texture coordinates and its size in pixels, retained while the GPU copies' version is
	// drawnVersion: -1 until the first draw, and after the image, the region or the cell changes.
	var drawnVersion = -1;
	var drawnTexture = 0;
	var drawnU0 = 0.;
	var drawnV0 = 0.;
	var drawnU1 = 1.;
	var drawnV1 = 1.;
	var drawnRegionWidth = 0;
	var drawnRegionHeight = 0;

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		if (refused("imageHandle") || value.toInt() == imageHandle.toInt())
			return imageHandle;
		Resources.beginObjectUse(value);
		var old = imageHandle;
		imageHandle = value;
		drawnVersion = -1;
		Resources.endObjectUse(old);
		return value;
	}

	function set_width(value:Float):Float
		return width = value > 0 ? value : 0;

	function set_height(value:Float):Float
		return height = value > 0 ? value : 0;

	function set_anchorX(value:Float):Float
		return anchorX = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_anchorY(value:Float):Float
		return anchorY = value > 0 ? (value < 1 ? value : 1) : 0;

	function get_regionX():Int {
		if (cellIndex < 0)
			return regionLeft;
		var columns = cellColumns();
		return columns > 0 ? (cellIndex % columns) * cellWidth : 0;
	}

	function get_regionY():Int {
		if (cellIndex < 0)
			return regionTop;
		var columns = cellColumns();
		return columns > 0 ? Std.int(cellIndex / columns) * cellHeight : 0;
	}

	function get_regionWidth():Int {
		if (cellIndex >= 0)
			return cellWidth;
		if (regionColumns >= 0)
			return regionColumns;
		var image = imageHandle.resource;
		return image != null ? image.width : 0;
	}

	function get_regionHeight():Int {
		if (cellIndex >= 0)
			return cellHeight;
		if (regionRows >= 0)
			return regionRows;
		var image = imageHandle.resource;
		return image != null ? image.height : 0;
	}

	function set_regionX(value:Int):Int {
		setRegion(value, regionY, regionWidth, regionHeight);
		return value;
	}

	function set_regionY(value:Int):Int {
		setRegion(regionX, value, regionWidth, regionHeight);
		return value;
	}

	function set_regionWidth(value:Int):Int {
		setRegion(regionX, regionY, value, regionHeight);
		return value;
	}

	function set_regionHeight(value:Int):Int {
		setRegion(regionX, regionY, regionWidth, value);
		return value;
	}

	// The cells across the image, 0 while the image isn't ready.
	function cellColumns():Int {
		var image = imageHandle.resource;
		return image != null && cellWidth > 0 ? Std.int(image.width / cellWidth) : 0;
	}

	// The sprite's drawn width in the layer's units: its width, or the region's, or FAILED_SIZE after the image's load failed. 0 while
	// the image loads.
	function quadWidth():Float {
		if (width > 0)
			return width;
		if (imageHandle.toInt() != 0 && imageHandle.failed)
			return FAILED_SIZE;
		return regionWidth;
	}

	function quadHeight():Float {
		if (height > 0)
			return height;
		if (imageHandle.toInt() != 0 && imageHandle.failed)
			return FAILED_SIZE;
		return regionHeight;
	}

	// The sprite's quad written through the camera's view: its image's region, or a magenta quad after the image's load failed, or a
	// white one without an image. The texture and the region are resolved again only after the GPU copies or the sprite changed.
	override function drawQuads(renderer:Renderer):Void {
		var quads = renderer.useQuads();
		var texture:Int, u0 = 0., v0 = 0., u1 = 1., v1 = 1., color = tint;
		var w = width, h = height;
		if (imageHandle.toInt() == 0)
			texture = quads.white();
		else if (drawnVersion == GpuImages.version || resolve(renderer)) {
			texture = drawnTexture;
			u0 = drawnU0;
			v0 = drawnV0;
			u1 = drawnU1;
			v1 = drawnV1;
			if (w <= 0)
				w = drawnRegionWidth;
			if (h <= 0)
				h = drawnRegionHeight;
		} else if (imageHandle.failed) {
			texture = quads.white();
			color = 0xffff00ff;
			if (w <= 0)
				w = FAILED_SIZE;
			if (h <= 0)
				h = FAILED_SIZE;
		} else
			return;
		if (w <= 0 || h <= 0)
			return;
		if (flipX) {
			var swap = u0;
			u0 = u1;
			u1 = swap;
		}
		if (flipY) {
			var swap = v0;
			v0 = v1;
			v1 = swap;
		}
		var left = -anchorX * w, top = -anchorY * h;
		Walk2d.writeQuad(quads, drawnWorld, Walk2d.programOf(quads, blend), texture, left, top, left + w, top + h, u0, v0, u1, v1, color, drawnOpacity);
	}

	// The image's texture, the region in texture coordinates and the region's size retained for the draws that follow. Returns false
	// while the image isn't ready.
	function resolve(renderer:Renderer):Bool {
		var image = imageHandle.resource;
		if (image == null)
			return false;
		var x:Int, y:Int, w:Int, h:Int;
		if (cellIndex < 0) {
			x = regionLeft;
			y = regionTop;
			w = regionColumns >= 0 ? regionColumns : image.width;
			h = regionRows >= 0 ? regionRows : image.height;
		} else {
			var columns = cellWidth > 0 ? Std.int(image.width / cellWidth) : 0;
			x = columns > 0 ? (cellIndex % columns) * cellWidth : 0;
			y = columns > 0 ? Std.int(cellIndex / columns) * cellHeight : 0;
			w = cellWidth;
			h = cellHeight;
		}
		var imageWidth = image.width, imageHeight = image.height;
		drawnTexture = renderer.useImages().texture(imageHandle);
		drawnU0 = x / imageWidth;
		drawnV0 = y / imageHeight;
		drawnU1 = (x + w) / imageWidth;
		drawnV1 = (y + h) / imageHeight;
		drawnRegionWidth = w;
		drawnRegionHeight = h;
		drawnVersion = GpuImages.version;
		return true;
	}

	// Whether a place in local units is within the sprite's quad. A sprite whose image loads isn't drawn.
	override function hits(x:Float, y:Float):Bool {
		if (imageHandle.toInt() != 0 && imageHandle.resource == null && !imageHandle.failed)
			return false;
		var w = quadWidth(), h = quadHeight();
		var left = -anchorX * w, top = -anchorY * h;
		return w > 0 && h > 0 && helix.gyre.renderer.Pick2d.within(x, y, left, top, left + w, top + h);
	}

	// The quad's four corners through the node's world matrix, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var w = quadWidth(), h = quadHeight();
		if (w <= 0 || h <= 0)
			return drawn;
		var left = -anchorX * w,
			top = -anchorY * h,
			right = left + w,
			bottom = top + h;
		var a = world.a, b = world.b, c = world.c, d = world.d, tx = world.tx, ty = world.ty;
		box.expand(a * left + c * top + tx, b * left + d * top + ty);
		box.expand(a * left + c * bottom + tx, b * left + d * bottom + ty);
		box.expand(a * right + c * bottom + tx, b * right + d * bottom + ty);
		box.expand(a * right + c * top + tx, b * right + d * top + ty);
		return true;
	}

	// The sprite's use of its image ended with the sprite.
	override function disposeTree():Void {
		super.disposeTree();
		imageHandle = ResourceHandle.none;
	}
}
