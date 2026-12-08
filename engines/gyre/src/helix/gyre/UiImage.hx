package helix.gyre;

import helix.gyre.renderer.GpuImages;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;
import helix.platform.Sampling;
import helix.services.images.ImageData;

/** Represents an image, or a region of one, stretched to the node's size: an icon, a portrait.

	The node uses its image's resource while the image is assigned, and the use ends when the node is disposed. While its image loads,
	the node isn't drawn. After the image's load failed, the node's rectangle is drawn solid magenta, and a node whose size is set from
	the image is 32 by 32 design pixels, as `UiImageBatch`'s quads are. */
class UiImage extends UiNode {
	/** Creates a node drawing an image at the image's size. An image that isn't ready yet sets the node's size once it is ready, unless
		the size was set before then. An image whose load failed sets the node's size to 32 by 32 design pixels, unless the size was set
		before then, and an image ready later, reloaded or assigned, sets the image's size.

		@param imageHandle  The image's handle. */
	public function new(imageHandle:ResourceHandle<ImageData>) {
		super();
		UiPass.install();
		this.imageHandle = imageHandle;
		var image = imageHandle.resource;
		if (image != null) {
			width = image.width;
			height = image.height;
		} else
			sizePending = true;
	}

	/** Gets or sets the image. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets the tint, the color the image is multiplied by, `0xAARRGGBB`. White by default. */
	public var tint:Int = 0xffffffff;

	/** Gets or sets the left of the region of the image drawn, in the image's pixels. 0 by default. */
	public var regionX(get, set):Int;

	/** Gets or sets the top of the region of the image drawn, in the image's pixels. 0 by default. */
	public var regionY(get, set):Int;

	/** Gets or sets the width of the region of the image drawn, in the image's pixels. The image's width by default. */
	public var regionWidth(get, set):Int;

	/** Gets or sets the height of the region of the image drawn, in the image's pixels. The image's height by default. */
	public var regionHeight(get, set):Int;

	/** Sets all four values of the region at once. The node's size remains unchanged.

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

	/** Sets the region of the image drawn to one cell of a grid of equal cells, for an icon in an atlas. The node's size remains
		unchanged.

		@param cellIndex  The cell's index, counted from the top left along each row.
		@param cellWidth  A cell's width, in the image's pixels.
		@param cellHeight  A cell's height, in the image's pixels. */
	public function setCell(cellIndex:Int, cellWidth:Int, cellHeight:Int):Void {
		drawnVersion = -1;
		this.cellIndex = cellIndex < 0 ? 0 : cellIndex;
		this.cellWidth = cellWidth;
		this.cellHeight = cellHeight;
	}

	// Whether the node's size is set from the image once the image is ready; and whether the node's size is FAILED_SIZE, set as the
	// image's load failed, which a later load that is ready replaces.
	var sizePending = false;
	var failedSized = false;

	// A node's width and height while its image's load failed and its size is set from the image, in design pixels.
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
	// The texture last drawn and its region in texture coordinates, retained while the GPU copies' version is drawnVersion: -1 until the
	// first draw, and after the image, the region or the cell changes.
	var drawnVersion = -1;
	var drawnTexture = 0;
	var drawnU0 = 0.;
	var drawnV0 = 0.;
	var drawnU1 = 1.;
	var drawnV1 = 1.;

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

	// The image's size, once the image is ready, when the node's size wasn't set before then; FAILED_SIZE while the image's load failed.
	override function prepare():Void {
		if (!sizePending)
			return;
		var image = imageHandle.resource;
		if (image == null) {
			if (imageHandle.failed && width == 0 && height == 0) {
				width = height = FAILED_SIZE;
				failedSized = true;
			}
			return;
		}
		sizePending = false;
		if (width == 0 && height == 0 || failedSized && width == FAILED_SIZE && height == FAILED_SIZE) {
			width = image.width;
			height = image.height;
		}
		failedSized = false;
	}

	// The region of the image's copy on the GPU stretched over the node. The node isn't drawn while its image loads, and is a magenta
	// rectangle after the load failed. The texture and the region are resolved again only after the GPU copies or the node changed.
	override function draw(renderer:Renderer, opacity:Float):Void {
		if (drawnVersion != GpuImages.version && !resolve(renderer)) {
			if (imageHandle.toInt() != 0 && imageHandle.failed) {
				var quads = renderer.useQuads();
				quads.add(quads.white(), Sampling.NEAREST, laidLeft, laidTop, laidLeft + laidWidth, laidTop + laidHeight, 0, 0, 1, 1, 0xffff00ff, opacity);
			}
			return;
		}
		renderer.useQuads()
			.add(drawnTexture, Sampling.LINEAR, laidLeft, laidTop, laidLeft + laidWidth, laidTop + laidHeight, drawnU0, drawnV0, drawnU1, drawnV1, tint,
				opacity);
	}

	// The image's texture and the region in texture coordinates retained for the draws that follow. Returns false while the image isn't
	// ready.
	function resolve(renderer:Renderer):Bool {
		if (imageHandle.toInt() == 0)
			return false;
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
		var width = image.width, height = image.height;
		drawnTexture = renderer.useImages().texture(imageHandle);
		drawnU0 = x / width;
		drawnV0 = y / height;
		drawnU1 = (x + w) / width;
		drawnV1 = (y + h) / height;
		drawnVersion = GpuImages.version;
		return true;
	}

	// The node's use of its image ended with the node.
	override function disposeTree():Void {
		super.disposeTree();
		imageHandle = ResourceHandle.none;
	}
}
