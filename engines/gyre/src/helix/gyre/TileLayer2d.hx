package helix.gyre;

import helix.formats.tiled.TiledLayer;
import helix.formats.tiled.TiledMap;
import helix.formats.tiled.TiledTile;
import helix.geometry.Aabb2d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Tiles2d;
import helix.gyre.renderer.Walk2d;
import helix.math.Matrix3;
import helix.math.Vector2;

/** Represents a tile layer of a `TileMap2d`: a grid of cells, each a global tile id with its flip bits, drawn from the map's tilesets.

	A cell is `TileMap2d.tileWidth` by `tileHeight` of the node's local units, the map's pixels, from the map's top left corner; an
	infinite map's layer starts at `firstColumn` and `firstRow`, which may be negative. A tile is drawn from its cell's bottom left corner
	at its own size, moved by its tileset's offset, flipped as its id's bits state (`TiledMap.FLIPPED_HORIZONTALLY`,
	`FLIPPED_VERTICALLY`, `FLIPPED_DIAGONALLY`), its pixels sampled nearest. An animated tile displays its frames on the scene's clock, the
	real one under `Always`, every cell of it in step. A tile whose image failed to load is drawn magenta.

	The layer's cells are its own copy of the map's: `setCell` changes this layer alone, and is drawn at the next frame. Only the cells in
	the camera's view are written each frame, so a large map costs the cells its view displays. The tiles of one image in a layer are one
	draw, unless the map's tiles reach out of their cells, when they are drawn in the map's render order and a draw ends where the image
	changes. */
class TileLayer2d extends Node2d {
	/** Gets the layer as the map's data has it. */
	public final tiledLayer:TiledLayer;

	/** Gets or sets the color the layer's tiles are multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'. */
	public var tint:Int;

	/** Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'. 1 moves with the map,
		0 stays in place in the view. The layer is moved by the camera's distance from the map's parallax origin
		(`TiledMap.parallaxOriginX`) times 1 less this. */
	public final parallaxX:Float;

	/** Gets how far the layer moves on y for a move of the camera. */
	public final parallaxY:Float;

	/** Gets the layer's first column: negative or past 0 in an infinite map. */
	public final firstColumn:Int;

	/** Gets the layer's first row. */
	public final firstRow:Int;

	/** Gets the count of the layer's columns. */
	public final columnCount:Int;

	/** Gets the count of the layer's rows. */
	public final rowCount:Int;

	/** Gets or sets a value indicating whether the layer's tiles stop bodies (`Body2d`). False by default.

		A tile is solid where the rectangles of its collision shapes are, drawn in Tiled's collision editor, and follow its flips. A tile
		without one is solid in its whole cell. The collision shapes that aren't rectangles are ignored, logged once for a map. A cell
		set by `setCell` changes at the next step.

		The tiles are those of an orthogonal map. They are solid where the layer's node is: its place, turn and scale apply, and its
		parallax doesn't, so a solid layer's is 1. They stay solid while the layer isn't visible. A tile meets the bodies whose
		`Collider2d.mask` includes group 1.

		A layer that the application moves, itself or with its map or a node above, moves the bodies standing on its tiles and pushes the
		bodies it moves into, as a moved `Collider2d` does. A body stops moving with it once `setCell` empties the cell it stands on. To
		place the layer elsewhere at once, set `solid` to false for a step.

		A map loaded again has the same layers solid. Its layers are other nodes, created at the map's place: the bodies on the old layers
		aren't moved by the change. */
	public var solid(default, set):Bool = false;

	/** Returns a cell's global tile id, its flip bits included (`TiledMap.ID_MASK`).

		@param column  The cell's column, from `firstColumn`.
		@param row  The cell's row, from `firstRow`.
		@return  The global id, or 0 for an empty cell or a place outside the layer. */
	public function getCell(column:Int, row:Int):Int {
		var c = column - firstColumn, r = row - firstRow;
		return c >= 0 && r >= 0 && c < columnCount && r < rowCount ? cells[r * columnCount + c] : 0;
	}

	/** Sets a cell's global tile id, its flip bits included, drawn at the next frame. 0 empties the cell.

		@param column  The cell's column, from `firstColumn`.
		@param row  The cell's row, from `firstRow`.
		@param globalId  The global id: a tileset's `firstGlobalId` plus the tile's id, and the flip bits (`TiledMap.FLIPPED_HORIZONTALLY`).
		@return  False when the place is outside the layer or the id isn't a tile of the map's tilesets. */
	public function setCell(column:Int, row:Int, globalId:Int):Bool {
		if (refused("setCell"))
			return false;
		var c = column - firstColumn, r = row - firstRow;
		if (c < 0
			|| r < 0
			|| c >= columnCount
			|| r >= rowCount
			|| (globalId & TiledMap.ID_MASK != 0 && !map.parts.hasTile(globalId)))
			return false;
		cells[r * columnCount + c] = globalId;
		if (globalId != 0)
			use(globalId);
		return true;
	}

	/** Returns a cell's tile as its tileset lists it, with its class, properties, animation and collision shapes.

		@param column  The cell's column, from `firstColumn`.
		@param row  The cell's row, from `firstRow`.
		@return  The tile, or null for an empty cell, a place outside the layer, or a tile its tileset doesn't list. */
	public function getTile(column:Int, row:Int):Null<TiledTile> {
		var id = getCell(column, row);
		return id == 0 || map.builtData == null ? null : map.builtData.map.findTile(id);
	}

	/** Returns the column containing a place in the node's local units, the map's pixels. A place outside the layer returns a column
		outside it.

		@param x  The place's x, in the node's local units.
		@return  The column. */
	public function getColumnAt(x:Float):Int
		return Math.floor(x / tileWidth);

	/** Returns the row containing a place in the node's local units, the map's pixels. A place outside the layer returns a row outside it.

		@param y  The place's y, in the node's local units, growing downward.
		@return  The row. */
	public function getRowAt(y:Float):Int
		return Math.floor(y / tileHeight);

	/** Computes the middle of a cell in the node's local units, the map's pixels.

		@param column  The cell's column.
		@param row  The cell's row.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The cell's middle. */
	public function computeCellCenter(column:Int, row:Int, ?out:Vector2):Vector2 {
		var x = (column + .5) * tileWidth, y = (row + .5) * tileHeight;
		return out == null ? new Vector2(x, y) : out.set(x, y);
	}

	function set_solid(value:Bool):Bool {
		solid = value;
		if (value)
			helix.gyre.collision.SolidTiles2d.add(this);
		return value;
	}

	// The map the layer is in.
	final map:TileMap2d;
	// The cells, row by row.
	final cells:Array<Int>;
	// The map's cell size.
	final tileWidth:Int;
	final tileHeight:Int;
	// The images the cells' tiles have been drawn from, each once, so the layer is drawn image by image; an index in the parts'
	// imageHandles, or -1 for a tile without an image.
	final usedImages:Array<Int> = [];

	// Created by its map, as the map's layers are.

	@:allow(helix.gyre)
	function new(map:TileMap2d, layer:TiledLayer, tint:Int, parallaxX:Float, parallaxY:Float) {
		super();
		drawsQuad = true;
		this.map = map;
		tiledLayer = layer;
		this.tint = tint;
		this.parallaxX = parallaxX;
		this.parallaxY = parallaxY;
		firstColumn = layer.firstColumn;
		firstRow = layer.firstRow;
		columnCount = layer.columnCount;
		rowCount = layer.rowCount;
		cells = [for (id in layer.cells) id];
		var data = map.builtData.map;
		tileWidth = data.tileWidth;
		tileHeight = data.tileHeight;
		for (id in cells)
			if (id != 0)
				use(id);
	}

	// A tile's images added to those the layer draws from: its own, and its animation's frames'.
	function use(globalId:Int):Void {
		var parts = map.parts;
		var id = globalId & TiledMap.ID_MASK;
		if (!parts.hasTile(id))
			return;
		addImage(parts.tileImages[id]);
		var first = parts.animationFirsts[id];
		if (first >= 0)
			for (i in 0...parts.animationCounts[id]) {
				var frame = parts.frameIds[first + i] & TiledMap.ID_MASK;
				if (frame < parts.tileImages.length)
					addImage(parts.tileImages[frame]);
			}
	}

	function addImage(image:Int):Void
		if (usedImages.indexOf(image) < 0)
			usedImages.push(image);

	// The layer's move for the parallax, in the layer's units, through the map's world as drawn: the view's middle's distance from the
	// map's parallax origin, times 1 less the parallax.
	@:allow(helix.gyre)
	static var shiftX = 0.;
	@:allow(helix.gyre)
	static var shiftY = 0.;

	@:allow(helix.gyre)
	static function computeShift(map:TileMap2d, parallaxX:Float, parallaxY:Float):Void {
		shiftX = shiftY = 0;
		if (parallaxX == 1 && parallaxY == 1)
			return;
		var world = map.drawnWorld, data = map.builtData;
		if (world == null || data == null)
			return;
		var ox = data.map.parallaxOriginX, oy = data.map.parallaxOriginY;
		var originX = world.a * ox + world.c * oy + world.tx,
			originY = world.b * ox + world.d * oy + world.ty;
		shiftX = (Walk2d.viewX - originX) * (1 - parallaxX);
		shiftY = (Walk2d.viewY - originY) * (1 - parallaxY);
	}

	// A place in a layer's node's local units, before the layer's parallax moved it: written by unshift.
	@:allow(helix.gyre)
	static var localX = 0.;
	@:allow(helix.gyre)
	static var localY = 0.;

	// A place in a layer's node's local units moved back by the layer's parallax shift, which is in the layer's units, through the
	// node's drawn world's linear part.

	@:allow(helix.gyre)
	static function unshift(node:Node2d, map:TileMap2d, parallaxX:Float, parallaxY:Float, x:Float, y:Float):Void {
		computeShift(map, parallaxX, parallaxY);
		localX = x;
		localY = y;
		var world = node.drawnWorld;
		if ((shiftX == 0 && shiftY == 0) || world == null)
			return;
		var determinant = world.a * world.d - world.b * world.c;
		if (determinant == 0)
			return;
		localX -= (world.d * shiftX - world.c * shiftY) / determinant;
		localY -= (world.a * shiftY - world.b * shiftX) / determinant;
	}

	// The cells in the camera's view written into the quad batch: image by image, or in the map's render order when the map's tiles
	// reach out of their cells.
	override function drawQuads(renderer:Renderer):Void {
		var parts = map.sync();
		if (parts == null || !parts.drawn || drawnWorld == null || columnCount == 0 || rowCount == 0)
			return;
		computeShift(map, parallaxX, parallaxY);
		Tiles2d.begin(drawnWorld, shiftX, shiftY);
		if (!Tiles2d.computeVisible())
			return;
		var c0 = Math.floor(Tiles2d.visibleLeft / tileWidth) - parts.reachRight - firstColumn,
			c1 = Math.floor(Tiles2d.visibleRight / tileWidth) + parts.reachLeft - firstColumn,
			r0 = Math.floor(Tiles2d.visibleTop / tileHeight) - parts.reachDown - firstRow,
			r1 = Math.floor(Tiles2d.visibleBottom / tileHeight) + parts.reachUp - firstRow;
		if (c0 < 0)
			c0 = 0;
		if (r0 < 0)
			r0 = 0;
		if (c1 > columnCount - 1)
			c1 = columnCount - 1;
		if (r1 > rowCount - 1)
			r1 = rowCount - 1;
		if (c0 > c1 || r0 > r1)
			return;
		var seconds = map.clock();
		if (!parts.overlaps) {
			for (image in usedImages)
				drawCells(renderer, parts, image, c0, c1, r0, r1, 1, 1, seconds);
			return;
		}
		var order = map.builtData.map.renderOrder;
		var across = order == "left-down" || order == "left-up" ? -1 : 1,
			down = order == "right-up" || order == "left-up" ? -1 : 1;
		drawCells(renderer, parts, -2, c0, c1, r0, r1, across, down, seconds);
	}

	// The cells from c0 to c1 and r0 to r1 written, in the directions across and down: those of an image's tiles, or every tile for -2.
	function drawCells(renderer:Renderer, parts:TileMapParts, image:Int, c0:Int, c1:Int, r0:Int, r1:Int, across:Int, down:Int, seconds:Float):Void {
		var quads = renderer.useQuads();
		var texture = -1, textureImage = -3, color = tint;
		var rows = r1 - r0 + 1, columns = c1 - c0 + 1;
		for (j in 0...rows) {
			var r = down > 0 ? r0 + j : r1 - j;
			var rowAt = r * columnCount;
			for (i in 0...columns) {
				var c = across > 0 ? c0 + i : c1 - i;
				var globalId = cells[rowAt + c];
				if (globalId == 0)
					continue;
				var id = globalId & TiledMap.ID_MASK;
				if (id >= parts.tileImages.length || parts.tileImages[id] < 0)
					continue;
				var shown = parts.animationFirsts[id] >= 0 ? parts.shownId(id, seconds) : id;
				if (shown >= parts.tileImages.length)
					continue;
				var tileImage = parts.tileImages[shown];
				if (image != -2 && tileImage != image)
					continue;
				if (tileImage != textureImage) {
					textureImage = tileImage;
					var handle = parts.imageHandles[tileImage];
					if (handle.toInt() == 0 || handle.resource == null) {
						texture = quads.white();
						color = 0xffff00ff;
					} else {
						texture = renderer.useImages().texture(handle);
						color = tint;
					}
				}
				writeTile(quads, parts, texture, shown, globalId, (c + firstColumn) * tileWidth, (r + firstRow + 1) * tileHeight, color);
			}
		}
	}

	// A tile's quad, its cell's bottom left corner at left, bottom, at its drawn size, moved by its tileset's offset and flipped.
	function writeTile(quads:helix.gyre.renderer.QuadBatch, parts:TileMapParts, texture:Int, shown:Int, globalId:Int, left:Float, bottom:Float,
			color:Int):Void {
		var w = parts.tileWidths[shown], h = parts.tileHeights[shown];
		var flips = Tiles2d.flipsOf(globalId);
		if (flips & 1 != 0) {
			var swap = w;
			w = h;
			h = swap;
		}
		var x = left + parts.tileOffsetX[shown],
			y = bottom + parts.tileOffsetY[shown];
		Tiles2d.quad(quads, texture, 0, x, y - h, x + w, y, flips, parts.tileU0[shown], parts.tileV0[shown], parts.tileU1[shown], parts.tileV1[shown], color,
			drawnOpacity);
	}

	// Whether a place in local units is within a tile drawn there: the cells whose tiles can reach it tested, as drawn this frame.
	override function hits(x:Float, y:Float):Bool {
		var parts = map.sync();
		if (parts == null || !parts.drawn)
			return false;
		unshift(this, map, parallaxX, parallaxY, x, y);
		x = localX;
		y = localY;
		var column = Math.floor(x / tileWidth),
			row = Math.floor(y / tileHeight);
		var seconds = map.clock();
		for (r in row - parts.reachDown...row + parts.reachUp + 1)
			for (c in column - parts.reachRight...column + parts.reachLeft + 1) {
				var globalId = getCell(c, r);
				var id = globalId & TiledMap.ID_MASK;
				if (globalId == 0 || !parts.hasTile(id))
					continue;
				var shown = parts.animationFirsts[id] >= 0 ? parts.shownId(id, seconds) : id;
				var w = parts.tileWidths[shown], h = parts.tileHeights[shown];
				if (Tiles2d.flipsOf(globalId) & 1 != 0) {
					var swap = w;
					w = h;
					h = swap;
				}
				var left = c * tileWidth + parts.tileOffsetX[shown],
					bottom = (r + 1) * tileHeight + parts.tileOffsetY[shown];
				if (x >= left && x < left + w && y >= bottom - h && y < bottom)
					return true;
			}
		return false;
	}

	// Every tile's rectangle through the node's world matrix, added to the subtree's box: each cell read.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var parts = map.sync();
		if (parts == null || !parts.drawn)
			return drawn;
		var left = Math.POSITIVE_INFINITY,
			top = Math.POSITIVE_INFINITY,
			right = Math.NEGATIVE_INFINITY,
			bottom = Math.NEGATIVE_INFINITY;
		for (r in 0...rowCount)
			for (c in 0...columnCount) {
				var globalId = cells[r * columnCount + c];
				var id = globalId & TiledMap.ID_MASK;
				if (globalId == 0 || !parts.hasTile(id))
					continue;
				var w = parts.tileWidths[id], h = parts.tileHeights[id];
				if (Tiles2d.flipsOf(globalId) & 1 != 0) {
					var swap = w;
					w = h;
					h = swap;
				}
				var x = (c + firstColumn) * tileWidth + parts.tileOffsetX[id],
					y = (r + firstRow + 1) * tileHeight + parts.tileOffsetY[id];
				if (x < left)
					left = x;
				if (x + w > right)
					right = x + w;
				if (y - h < top)
					top = y - h;
				if (y > bottom)
					bottom = y;
			}
		if (left > right)
			return drawn;
		var a = world.a, b = world.b, c = world.c, d = world.d, tx = world.tx, ty = world.ty;
		box.expand(a * left + c * top + tx, b * left + d * top + ty);
		box.expand(a * left + c * bottom + tx, b * left + d * bottom + ty);
		box.expand(a * right + c * bottom + tx, b * right + d * bottom + ty);
		box.expand(a * right + c * top + tx, b * right + d * top + ty);
		return true;
	}
}
