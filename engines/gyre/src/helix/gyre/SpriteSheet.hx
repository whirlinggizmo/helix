package helix.gyre;

import helix.services.images.ImageData;

/** Represents a sprite sheet: an image, the cells cut from it, and the clips that show its cells in turn, played by `AnimatedSprite2d`.

	A sheet is a resource. `Resources.createSpriteSheet` cuts equal cells from an image, counted from the top left along each row, and its
	clips are added with `addClip`. `Resources.loadSpriteSheet` reads a sheet exported by Aseprite: its frames are the cells, in the
	file's order, and its tags are the clips.

	A clip is a list of frames, each a cell shown for a number of seconds. The sheet retains its image, and the image's use ends when the
	sheet is released. */
class SpriteSheet {
	/** Gets the image the cells are cut from. */
	public var imageHandle(default, null):ResourceHandle<ImageData>;

	/** Gets the count of cells. A sheet of equal cells counts the whole cells across and down its image, 0 while the image loads or after
		the image's load failed. */
	public var cellCount(get, never):Int;

	/** Gets the clips' names, in the order they were added. The array is the sheet's own. */
	public var clipNames(default, null):Array<String> = [];

	/** Returns whether the sheet contains a clip.

		@param name  The clip's name.
		@return  True when the sheet contains the clip. */
	public function hasClip(name:String):Bool
		return findClip(name) >= 0;

	/** Returns the count of a clip's frames.

		@param name  The clip's name.
		@return  The count, or 0 when the sheet doesn't contain the clip. */
	public function getFrameCount(name:String):Int {
		var clipIndex = findClip(name);
		return clipIndex < 0 ? 0 : clipLengths[clipIndex];
	}

	/** Adds a clip of the sheet's cells, each frame shown for the same time.

		A cell is counted from the top left along each row. A cell past the image's last is refused once the image is ready, and a cell
		added while the image loads that turns out to be past it isn't drawn.

		```haxe
		var sheet = resources.createSpriteSheet(resources.loadImageData("hero.png"), 32, 32);
		sheet.resource.addClip("run", [8, 9, 10, 11], 12);
		```

		@param name  The clip's name, which `AnimatedSprite2d.play` accepts.
		@param cellIndices  The cells shown, in order. The array is copied.
		@param framesPerSecond  Optional. How many frames are shown a second. 10 by default.
		@throws String  A sheet read from a file, an empty name, a name the sheet already contains, an empty list of cells, a negative
			cell, a cell past the image's last, or a rate that isn't more than 0. */
	public function addClip(name:String, cellIndices:Array<Int>, framesPerSecond:Float = 10):Void {
		if (fromFile)
			throw 'sprite sheet: addClip is refused on a sheet read from a file, whose clips are its tags';
		if (name == null || name == "")
			throw 'sprite sheet: addClip requires a clip\'s name, not an empty one';
		if (findClip(name) >= 0)
			throw 'sprite sheet: the sheet already contains a clip named $name';
		if (cellIndices == null || cellIndices.length == 0)
			throw 'sprite sheet: the clip $name requires one cell or more';
		if (!(framesPerSecond > 0))
			throw 'sprite sheet: the clip $name requires more than 0 frames a second, not $framesPerSecond';
		var cells = cellCount;
		for (cellIndex in cellIndices)
			if (cellIndex < 0 || (imageHandle.ready && cellIndex >= cells))
				throw 'sprite sheet: the clip $name\'s cell $cellIndex is outside the sheet\'s $cells cells';
		var seconds = 1 / framesPerSecond;
		addFrames(name, cellIndices, [for (_ in cellIndices) seconds]);
	}

	// A sheet of equal cells (cellWidth and cellHeight above 0), or of the cells listed (a file's: cellWidth 0, CELL values a cell).

	@:allow(helix.gyre)
	function new(imageHandle:ResourceHandle<ImageData>, cellWidth:Int, cellHeight:Int, cells:Null<Array<Int>>) {
		this.imageHandle = imageHandle;
		this.cellWidth = cellWidth;
		this.cellHeight = cellHeight;
		this.cells = cells;
		fromFile = cells != null;
	}

	// A listed cell's values: its rectangle in the image (left, top, width, height), and its place in the frame's untrimmed source (left,
	// top) and the source's size (width, height), as Aseprite writes a trimmed frame.
	@:allow(helix.gyre)
	static inline final CELL = 8;

	// A cell's width and height in an equal grid, 0 for a sheet of listed cells.
	@:allow(helix.gyre)
	final cellWidth:Int;
	@:allow(helix.gyre)
	final cellHeight:Int;
	// The listed cells, CELL values each, or null for a sheet of equal cells.
	@:allow(helix.gyre)
	final cells:Null<Array<Int>>;
	// Whether the sheet was read from a file, whose clips are its tags alone.
	final fromFile:Bool;
	// Each clip's first frame in the frames' arrays and its count of frames, by the clip's place in clipNames.
	@:allow(helix.gyre)
	final clipFirsts:Array<Int> = [];
	@:allow(helix.gyre)
	final clipLengths:Array<Int> = [];
	// Every clip's frames, clip after clip: each frame's cell and its seconds.
	@:allow(helix.gyre)
	final frameCells:Array<Int> = [];
	@:allow(helix.gyre)
	final frameSeconds:Array<Float> = [];

	// A clip's place in clipNames, or -1.

	@:allow(helix.gyre)
	function findClip(name:String):Int {
		for (i in 0...clipNames.length)
			if (clipNames[i] == name)
				return i;
		return -1;
	}

	// A clip added with its frames' cells and seconds, unchecked.

	@:allow(helix.gyre)
	function addFrames(name:String, cellIndices:Array<Int>, seconds:Array<Float>):Void {
		clipNames.push(name);
		clipFirsts.push(frameCells.length);
		clipLengths.push(cellIndices.length);
		for (i in 0...cellIndices.length) {
			frameCells.push(cellIndices[i]);
			frameSeconds.push(seconds[i]);
		}
	}

	function get_cellCount():Int {
		if (cells != null)
			return Std.int(cells.length / CELL);
		var image = imageHandle.resource;
		return image == null ? 0 : Std.int(image.width / cellWidth) * Std.int(image.height / cellHeight);
	}
}
