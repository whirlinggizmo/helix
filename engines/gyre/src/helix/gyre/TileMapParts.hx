package helix.gyre;

import helix.formats.tiled.TiledMap;
import helix.services.images.ImageData;
import helix.services.tilemaps.TileMapData;

/** A tile map's data's images, each a resource of its own retained by the data, and the tables its layers are drawn by: each global
	id's image, rectangle, drawn size, offset and animation. Registered as the data arrives, shared by every `TileMap2d` of the data, and
	the data's uses of its images ended with it. */
@:noCompletion
@:allow(helix.gyre)
class TileMapParts {
	// The parts of each tile map's data.
	static final byData = new haxe.ds.ObjectMap<TileMapData, TileMapParts>();

	// The handle of each image, by its index in the data's images; ResourceHandle.none for an image that couldn't be read.
	final imageHandles:Array<ResourceHandle<ImageData>> = [];
	// Each global id's image (an index in imageHandles, -1 for an id without a tile), its rectangle's texture coordinates, its drawn size
	// and its offset from its cell, by its id without its flip bits.
	final tileImages:Array<Int> = [];
	final tileU0:Array<Float> = [];
	final tileV0:Array<Float> = [];
	final tileU1:Array<Float> = [];
	final tileV1:Array<Float> = [];
	final tileWidths:Array<Float> = [];
	final tileHeights:Array<Float> = [];
	final tileOffsetX:Array<Float> = [];
	final tileOffsetY:Array<Float> = [];
	// Each object alignment's anchor in a tile object, by global id: the fraction across and down the object its x and y are at.
	final tileAnchorX:Array<Float> = [];
	final tileAnchorY:Array<Float> = [];
	// An animated tile's first frame in the frames, and its count of frames (0 for a tile that isn't animated), by global id.
	final animationFirsts:Array<Int> = [];
	final animationCounts:Array<Int> = [];
	// Each animation's total seconds, by its first frame.
	final animationTotals:Array<Float> = [];
	// The frames: each its tile's global id and its seconds.
	final frameIds:Array<Int> = [];
	final frameSeconds:Array<Float> = [];
	// Whether a tile can reach out of its cell: larger than the map's cells or offset, so a layer's tiles are drawn in the map's render
	// order rather than image by image. And how many cells a tile can reach past its own, on each side.
	var overlaps = false;
	var reachLeft = 0;
	var reachRight = 0;
	var reachUp = 0;
	var reachDown = 0;
	// Whether the map's tiles are drawn: an orthogonal map's. And whether a map that isn't was logged.
	var drawn = true;
	var warned = false;
	// The tiles' collision shapes, read by the first solid layer.
	var solidShapes:Null<helix.gyre.collision.TileShapes2d>;

	function new() {}

	// The parts of a tile map's data, or null for data that isn't registered.
	static function of(data:Null<TileMapData>):Null<TileMapParts>
		return data == null ? null : byData.get(data);

	// Registers a tile map's data's images, each a resource the data retains, and builds its tables, as the data arrives.
	static function register(resources:Resources, data:TileMapData):Void {
		var parts = new TileMapParts();
		byData.set(data, parts);
		for (image in data.images)
			parts.imageHandles.push(image == null ? ResourceHandle.none : new ResourceHandle(resources.createOwned(image, _ -> {})));
		parts.build(data);
	}

	// The data's uses of its images ended, as the data is released. False for data that isn't registered.
	static function unregister(resources:Resources, data:TileMapData):Bool {
		var parts = byData.get(data);
		if (parts == null)
			return false;
		byData.remove(data);
		for (handle in parts.imageHandles)
			resources.endUse(handle);
		parts.imageHandles.resize(0);
		return true;
	}

	// The tables of each global id the map's tilesets contain.
	function build(data:TileMapData):Void {
		var map = data.map;
		drawn = map.orientation == "orthogonal";
		var tilesets = map.tilesets;
		var last = 0;
		for (tileset in tilesets) {
			var end = tileset.firstGlobalId + tileset.tileCount;
			for (tile in tileset.tiles)
				if (tileset.firstGlobalId + tile.id + 1 > end)
					end = tileset.firstGlobalId + tile.id + 1;
			if (end - 1 > last)
				last = end - 1;
		}
		for (_ in 0...last + 1) {
			tileImages.push(-1);
			tileU0.push(0);
			tileV0.push(0);
			tileU1.push(0);
			tileV1.push(0);
			tileWidths.push(0);
			tileHeights.push(0);
			tileOffsetX.push(0);
			tileOffsetY.push(0);
			tileAnchorX.push(0);
			tileAnchorY.push(1);
			animationFirsts.push(-1);
			animationCounts.push(0);
		}
		var cellWidth = map.tileWidth, cellHeight = map.tileHeight;
		var widest = cellWidth * 1., tallest = cellHeight * 1., leftmost = 0., rightmost = 0., highest = 0., lowest = 0.;
		for (tilesetIndex in 0...tilesets.length) {
			var tileset = tilesets[tilesetIndex];
			var sheet = tileset.imagePath == "" ? -1 : data.findImage(tileset.imagePath, tileset.transparentColor);
			var anchorX = 0., anchorY = 1.;
			switch tileset.objectAlignment {
				case "topleft":
					anchorY = 0;
				case "top":
					anchorX = .5;
					anchorY = 0;
				case "topright":
					anchorX = 1;
					anchorY = 0;
				case "left":
					anchorY = .5;
				case "center":
					anchorX = .5;
					anchorY = .5;
				case "right":
					anchorX = 1;
					anchorY = .5;
				case "bottom":
					anchorX = .5;
				case "bottomright":
					anchorX = 1;
				case _:
			}
			// Each id the tileset contains: its image's grid, or the tiles it lists with their own images.
			var ids:Array<Int> = sheet >= 0
				|| tileset.imagePath != "" ? [for (i in 0...tileset.tileCount) i] : [for (t in tileset.tiles) t.id];
			for (id in ids) {
				var gid = tileset.firstGlobalId + id;
				if (findTilesetOf(map, gid) != tilesetIndex)
					continue;
				var tile = tileset.findTile(id);
				var image = sheet, x = 0, y = 0, w = tileset.tileWidth, h = tileset.tileHeight;
				if (tileset.imagePath != "") {
					x = tileset.getTileX(id);
					y = tileset.getTileY(id);
				} else if (tile != null) {
					image = data.findImage(tile.imagePath, 0);
					x = tile.x;
					y = tile.y;
					w = tile.width;
					h = tile.height;
				}
				var picture = image >= 0 ? data.images[image] : null;
				tileImages[gid] = image;
				if (picture != null) {
					// A sixteenth of a texel inside each edge, so a neighbour's texels aren't sampled at a tile's edge.
					tileU0[gid] = (x + 1 / 16) / picture.width;
					tileV0[gid] = (y + 1 / 16) / picture.height;
					tileU1[gid] = (x + w - 1 / 16) / picture.width;
					tileV1[gid] = (y + h - 1 / 16) / picture.height;
				}
				var drawnWidth:Float = w, drawnHeight:Float = h;
				if (tileset.tileRenderSize == "grid") {
					drawnWidth = cellWidth;
					drawnHeight = cellHeight;
					if (tileset.fillMode == "preserve-aspect-fit" && w > 0 && h > 0) {
						var scale = Math.min(cellWidth / w, cellHeight / h);
						drawnWidth = w * scale;
						drawnHeight = h * scale;
					}
				}
				tileWidths[gid] = drawnWidth;
				tileHeights[gid] = drawnHeight;
				tileOffsetX[gid] = tileset.tileOffsetX;
				tileOffsetY[gid] = tileset.tileOffsetY;
				tileAnchorX[gid] = anchorX;
				tileAnchorY[gid] = anchorY;
				var longest = Math.max(drawnWidth, drawnHeight);
				if (longest > widest)
					widest = longest;
				if (longest > tallest)
					tallest = longest;
				if (tileset.tileOffsetX < leftmost)
					leftmost = tileset.tileOffsetX;
				if (tileset.tileOffsetX > rightmost)
					rightmost = tileset.tileOffsetX;
				if (tileset.tileOffsetY < highest)
					highest = tileset.tileOffsetY;
				if (tileset.tileOffsetY > lowest)
					lowest = tileset.tileOffsetY;
				if (tile != null && tile.frames.length > 0) {
					animationFirsts[gid] = frameIds.length;
					animationCounts[gid] = tile.frames.length;
					var total = 0.;
					for (frame in tile.frames) {
						frameIds.push(tileset.firstGlobalId + frame.tileId);
						frameSeconds.push(frame.duration);
						total += frame.duration;
					}
					for (_ in 0...tile.frames.length)
						animationTotals.push(total);
				}
			}
		}
		// A tile is drawn from its cell's bottom left corner, so a larger one reaches right and up (a diagonal flip swaps its sides),
		// and its offset moves it.
		reachRight = Math.ceil((widest - cellWidth + rightmost) / cellWidth);
		reachUp = Math.ceil((tallest - cellHeight - highest) / cellHeight);
		reachLeft = Math.ceil(-leftmost / cellWidth);
		reachDown = Math.ceil(lowest / cellHeight);
		overlaps = reachRight > 0 || reachUp > 0 || reachLeft > 0 || reachDown > 0;
	}

	// The index of a global id's tileset, the flip bits ignored, or -1.
	static function findTilesetOf(map:TiledMap, gid:Int):Int
		return map.findTileset(gid);

	// Whether a global id, its flip bits ignored, names a tile of the map's tilesets.
	inline function hasTile(gid:Int):Bool {
		var id = gid & TiledMap.ID_MASK;
		return id < tileImages.length && tileImages[id] >= 0;
	}

	// The global id an animated tile displays at a clock's seconds: its frame's, or its own when it isn't animated.
	function shownId(id:Int, seconds:Float):Int {
		var first = animationFirsts[id];
		if (first < 0)
			return id;
		var total = animationTotals[first];
		if (!(total > 0))
			return frameIds[first];
		var at = seconds % total;
		if (at < 0)
			at += total;
		var count = animationCounts[id];
		for (i in 0...count) {
			at -= frameSeconds[first + i];
			if (at < 0)
				return frameIds[first + i] & TiledMap.ID_MASK;
		}
		return frameIds[first + count - 1] & TiledMap.ID_MASK;
	}
}
