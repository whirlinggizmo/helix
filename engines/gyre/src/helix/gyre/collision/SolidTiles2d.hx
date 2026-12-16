package helix.gyre.collision;

import helix.formats.tiled.TiledMap;
import helix.math.Matrix3;

/** The solid tile layers (`TileLayer2d.solid`), installed by the first: a tile is read from its cell each time, so a cell set is solid at
	once, and a large map costs the cells around the bodies. */
@:noCompletion
@:access(helix.gyre)
@:allow(helix.gyre)
class SolidTiles2d extends SolidSource2d {
	static var instance:Null<SolidTiles2d> = null;

	// The solid layers.
	final places:Array<TileLayerPlace2d> = [];
	// The shapes of the tiles gathered, and their count.
	final pool:Array<WorldShape2d> = [];
	var poolCount = 0;

	// Adds a tile layer that became solid.
	static function add(layer:TileLayer2d):Void {
		if (instance == null)
			Colliders2d.source = instance = new SolidTiles2d();
		for (place in instance.places)
			if (place.tiles == layer)
				return;
		instance.places.push(new TileLayerPlace2d(layer));
		Colliders2d.synced = false;
	}

	override function place():Void {
		smallest = Math.POSITIVE_INFINITY;
		var kept = 0;
		for (i in 0...places.length) {
			var place = places[i];
			place.layer = null;
			if (place.tiles.disposed && !reload(place))
				continue;
			if (!place.tiles.solid)
				continue;
			places[kept++] = place;
			read(place);
		}
		places.resize(kept);
	}

	// A layer whose map was loaded again replaced by the one created in its place: false once the map is disposed, or it isn't in the map
	// any more.
	static function reload(place:TileLayerPlace2d):Bool {
		var old = place.tiles, map = old.map;
		if (map.disposed)
			return false;
		if (map.sync() == null)
			return true;
		for (tiles in map.tileLayers)
			if (tiles.tiledLayer.id == old.tiledLayer.id && tiles.name == old.name) {
				if (tiles.solid)
					return false;
				place.tiles = tiles;
				@:bypassAccessor tiles.solid = true;
				// Another node, at the map's place: it hasn't moved.
				place.move.forget();
				return true;
			}
		return false;
	}

	// Where a layer is.
	function read(place:TileLayerPlace2d):Void {
		var tiles = place.tiles;
		if (tiles.disposed)
			return;
		var node:Node2d = tiles;
		while (node.parent != null)
			node = node.parent;
		var parts = tiles.map.sync();
		if (node.rootOf == null || parts == null || !parts.drawn)
			return;
		var world = tiles.computeWorld(place.world);
		if (world.invert(place.inverse) == null || !WorldShape2d.finite(world.tx) || !WorldShape2d.finite(world.ty))
			return;
		place.layer = cast node.rootOf;
		place.parts = parts;
		if (parts.solidShapes == null)
			parts.solidShapes = new TileShapes2d(tiles.map);
		place.shapes = parts.solidShapes;
		var across = tiles.tileWidth * Math.sqrt(world.a * world.a + world.b * world.b) / 2,
			down = tiles.tileHeight * Math.sqrt(world.c * world.c + world.d * world.d) / 2;
		smallest = Math.min(smallest, Math.min(across, down));
	}

	override function follow(scene:Scene):Void {
		for (place in places) {
			var layer = place.layer;
			if (layer != place.steppedLayer) {
				place.move.forget();
				place.steppedLayer = layer;
			}
			if (layer == null || layer.scene != scene)
				continue;
			var world = place.world;
			place.move.follow(world.a, world.b, world.c, world.d, world.tx, world.ty, true);
		}
	}

	override function findMoved(layer:SceneLayer2d):Int {
		var count = 0;
		for (place in places)
			if (place.layer == layer && place.move.moved && !place.tiles.disposed) {
				if (count < movedTiles.length) {
					movedTiles[count] = place.tiles;
					moves[count] = place.move;
				} else {
					movedTiles.push(place.tiles);
					moves.push(place.move);
				}
				count++;
			}
		return count;
	}

	override function moveUnder(layer:SceneLayer2d, tiles:TileLayer2d, column:Int, row:Int):Null<SolidMove2d> {
		for (place in places)
			if (place.tiles == tiles) {
				var globalId = tiles.getCell(column, row);
				if (place.layer != layer || !place.move.moved || tiles.disposed || globalId == 0 || !place.parts.hasTile(globalId))
					return null;
				return place.move;
			}
		return null;
	}

	override function gather(layer:SceneLayer2d, left:Float, top:Float, right:Float, bottom:Float):Void {
		poolCount = 0;
		for (place in places)
			if (place.layer == layer && !place.tiles.disposed)
				gatherCells(place, left, top, right, bottom);
	}

	// The box a box of the layer's units is in in a tile layer's, written by toLocal.
	var localLeft = 0.;
	var localTop = 0.;
	var localRight = 0.;
	var localBottom = 0.;

	function toLocal(place:TileLayerPlace2d, left:Float, top:Float, right:Float, bottom:Float):Void {
		var inverse = place.inverse;
		var x = (left + right) / 2,
			y = (top + bottom) / 2,
			hx = (right - left) / 2,
			hy = (bottom - top) / 2;
		var middleX = inverse.a * x + inverse.c * y + inverse.tx,
			middleY = inverse.b * x + inverse.d * y + inverse.ty;
		var wide = Math.abs(inverse.a) * hx + Math.abs(inverse.c) * hy,
			tall = Math.abs(inverse.b) * hx + Math.abs(inverse.d) * hy;
		localLeft = middleX - wide;
		localRight = middleX + wide;
		localTop = middleY - tall;
		localBottom = middleY + tall;
	}

	// A place in a layer's cells counted from its first, at most one cell out of the layer.
	static inline function cellAt(place:Float, size:Int, first:Int, count:Int):Int {
		var cell = Math.ffloor(place / size) - first;
		return cell < -1 ? -1 : cell > count ? count : Std.int(cell);
	}

	function gatherCells(place:TileLayerPlace2d, left:Float, top:Float, right:Float, bottom:Float):Void {
		toLocal(place, left, top, right, bottom);
		var tiles = place.tiles, shapes = place.shapes;
		var width = tiles.tileWidth, height = tiles.tileHeight;
		var c0 = cellAt(localLeft, width, tiles.firstColumn, tiles.columnCount) - shapes.reachRight,
			c1 = cellAt(localRight, width, tiles.firstColumn, tiles.columnCount) + shapes.reachLeft,
			r0 = cellAt(localTop, height, tiles.firstRow, tiles.rowCount) - shapes.reachDown,
			r1 = cellAt(localBottom, height, tiles.firstRow, tiles.rowCount) + shapes.reachUp;
		if (c0 < 0)
			c0 = 0;
		if (r0 < 0)
			r0 = 0;
		if (c1 >= tiles.columnCount)
			c1 = tiles.columnCount - 1;
		if (r1 >= tiles.rowCount)
			r1 = tiles.rowCount - 1;
		for (row in r0...r1 + 1)
			for (column in c0...c1 + 1) {
				var globalId = tiles.cells[row * tiles.columnCount + column];
				if (globalId == 0 || !place.parts.hasTile(globalId))
					continue;
				var first = shapes.firsts[globalId & TiledMap.ID_MASK];
				var c = column + tiles.firstColumn, r = row + tiles.firstRow;
				if (first < 0) {
					var shape = added(place, c, r, (c + .5) * width, (r + .5) * height, width / 2, 0, 0, height / 2);
					if (shape != null)
						shape.innerFaces = (isWhole(place, c - 1,
							r) ? WorldShape2d.LEFT : 0) | (isWhole(place, c + 1,
								r) ? WorldShape2d.RIGHT : 0) | (isWhole(place, c,
									r - 1) ? WorldShape2d.UP : 0) | (isWhole(place, c, r + 1) ? WorldShape2d.DOWN : 0);
				} else
					gatherRectangles(place, globalId, c, r, first);
			}
	}

	// Whether a cell's tile is solid in its whole cell.
	static function isWhole(place:TileLayerPlace2d, column:Int, row:Int):Bool {
		var globalId = place.tiles.getCell(column, row);
		return globalId != 0 && place.parts.hasTile(globalId) && place.shapes.firsts[globalId & TiledMap.ID_MASK] < 0;
	}

	// The rectangles of a tile's collision shapes, flipped as it is.
	function gatherRectangles(place:TileLayerPlace2d, globalId:Int, column:Int, row:Int, first:Int):Void {
		var id = globalId & TiledMap.ID_MASK;
		var parts = place.parts,
			rectangles = place.shapes.rectangles,
			tiles = place.tiles;
		var width = parts.tileWidths[id], height = parts.tileHeights[id];
		var flips = helix.gyre.renderer.Tiles2d.flipsOf(globalId);
		var left = column * tiles.tileWidth + parts.tileOffsetX[id],
			bottom = (row + 1) * tiles.tileHeight + parts.tileOffsetY[id];
		for (i in 0...place.shapes.counts[id]) {
			var at = first + i * 6;
			var x = rectangles[at],
				y = rectangles[at + 1],
				ux = rectangles[at + 2],
				uy = rectangles[at + 3],
				vx = rectangles[at + 4],
				vy = rectangles[at + 5];
			var w = width, h = height;
			if (flips & 1 != 0) {
				var swap = x;
				x = y;
				y = swap;
				swap = ux;
				ux = uy;
				uy = swap;
				swap = vx;
				vx = vy;
				vy = swap;
				w = height;
				h = width;
			}
			if (flips & 2 != 0) {
				x = w - x;
				ux = -ux;
				vx = -vx;
			}
			if (flips & 4 != 0) {
				y = h - y;
				uy = -uy;
				vy = -vy;
			}
			added(place, column, row, left + x, bottom - h + y, ux, uy, vx, vy);
		}
	}

	// A rectangle of a tile layer's units added to those gathered, or null when it doesn't have a size.
	function added(place:TileLayerPlace2d, column:Int, row:Int, x:Float, y:Float, ux:Float, uy:Float, vx:Float, vy:Float):Null<WorldShape2d> {
		if (poolCount == pool.length)
			pool.push(new WorldShape2d());
		var shape = pool[poolCount], world = place.world;
		shape.placeRectangle(world.a * x
			+ world.c * y
			+ world.tx, world.b * x
			+ world.d * y
			+ world.ty, world.a * ux
			+ world.c * uy,
			world.b * ux
			+ world.d * uy, world.a * vx
			+ world.c * vy, world.b * vx
			+ world.d * vy);
		if (!shape.valid)
			return null;
		poolCount++;
		shape.tileLayer = place.tiles;
		shape.column = column;
		shape.row = row;
		shape.innerFaces = 0;
		Motion2d.add(shape);
		return shape;
	}

	override function clip(layer:SceneLayer2d, x:Float, y:Float, dx:Float, dy:Float):Bool {
		clipStart = Math.POSITIVE_INFINITY;
		clipEnd = Math.NEGATIVE_INFINITY;
		for (place in places) {
			if (place.layer != layer || place.tiles.disposed)
				continue;
			var tiles = place.tiles,
				shapes = place.shapes,
				inverse = place.inverse;
			lineStart = 0;
			lineEnd = 1;
			// The ray in the tile layer's units, between its edges and the reach of its tiles.
			clipAxis(inverse.a * x + inverse.c * y + inverse.tx, inverse.a * dx + inverse.c * dy, (tiles.firstColumn - shapes.reachLeft) * tiles.tileWidth,
				(tiles.firstColumn + tiles.columnCount + shapes.reachRight) * tiles.tileWidth);
			clipAxis(inverse.b * x + inverse.d * y + inverse.ty, inverse.b * dx + inverse.d * dy, (tiles.firstRow - shapes.reachUp) * tiles.tileHeight,
				(tiles.firstRow + tiles.rowCount + shapes.reachDown) * tiles.tileHeight);
			if (lineStart > lineEnd)
				continue;
			clipStart = Math.min(clipStart, lineStart);
			clipEnd = Math.max(clipEnd, lineEnd);
		}
		return clipStart <= clipEnd;
	}

	var lineStart = 0.;
	var lineEnd = 0.;

	function clipAxis(from:Float, by:Float, low:Float, high:Float):Void {
		if (by == 0) {
			if (from < low || from > high)
				lineEnd = -1;
			return;
		}
		var first = (low - from) / by, second = (high - from) / by;
		lineStart = Math.max(lineStart, Math.min(first, second));
		lineEnd = Math.min(lineEnd, Math.max(first, second));
	}
}

/** Where a solid tile layer is. */
@:noCompletion
@:allow(helix.gyre)
private class TileLayerPlace2d {
	var tiles:TileLayer2d;
	// The layer it is in, or null while its tiles aren't tested.
	var layer:Null<SceneLayer2d> = null;
	var parts:Null<TileMapParts> = null;
	var shapes:Null<TileShapes2d> = null;
	// Its world matrix and that one's inverse.
	final world = new Matrix3();
	final inverse = new Matrix3();
	// How it moved in the step executing, and the layer it was stepped in last, or null.
	final move = new SolidMove2d();
	var steppedLayer:Null<SceneLayer2d> = null;

	function new(tiles:TileLayer2d)
		this.tiles = tiles;
}
