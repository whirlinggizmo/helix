package helix.gyre;

import haxe.ds.ReadOnlyArray;
import helix.formats.tiled.TiledLayer;
import helix.formats.tiled.TiledMap;
import helix.formats.tiled.TiledObject;
import helix.geometry.Aabb2d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Tiles2d;
import helix.math.Matrix3;

/** Represents an object layer of a `TileMap2d`: the layer's objects, read as data, and its tile objects drawn.

	An object's place, size and points are in the node's local units, the map's pixels, as `TiledObject` has them. What an object stands
	for is the application's: a spawn point, a trigger area, a path, read by name (`findObject`) or from `objects`. A visible tile object
	is drawn as a tile, placed by its tileset's object alignment, `width` by `height`, turned by its rotation and flipped; the layer's
	objects are drawn by their y, or in their order when the layer's draw order is `index`. The other shapes aren't drawn. */
class ObjectLayer2d extends Node2d {
	/** Gets the layer as the map's data has it. */
	public final tiledLayer:TiledLayer;

	/** Gets the layer's objects, in the map's order. */
	public var objects(get, never):ReadOnlyArray<TiledObject>;

	/** Gets or sets the color the layer's tile objects are multiplied by, 0xAARRGGBB: the layer's tint multiplied by its groups'. */
	public var tint:Int;

	/** Gets how far the layer moves on x for a move of the camera: the layer's parallax multiplied by its groups'. */
	public final parallaxX:Float;

	/** Gets how far the layer moves on y for a move of the camera. */
	public final parallaxY:Float;

	/** Returns the first object of a name.

		@param name  The object's name.
		@return  The object, or null when there isn't one. */
	public function findObject(name:String):Null<TiledObject> {
		for (object in tiledLayer.objects)
			if (object.name == name)
				return object;
		return null;
	}

	// The map the layer is in.
	final map:TileMap2d;
	// The indices of the tile objects drawn, in their draw order.
	final drawnObjects:Array<Int> = [];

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
		var list = layer.objects;
		for (i in 0...list.length)
			if (list[i].kind == Tile)
				drawnObjects.push(i);
		// By their y, as Tiled draws a layer whose order is topdown, the file's order retained for equal places.
		if (layer.drawOrder != "index")
			haxe.ds.ArraySort.sort(drawnObjects, (p, q) -> {
				var dy = list[p].y - list[q].y;
				dy < 0 ? -1 : dy > 0 ? 1 : p - q;
			});
	}

	function get_objects():ReadOnlyArray<TiledObject>
		return tiledLayer.objects;

	// Each visible tile object's quad written into the quad batch.
	override function drawQuads(renderer:Renderer):Void {
		var parts = map.sync();
		if (parts == null || !parts.drawn || drawnWorld == null || drawnObjects.length == 0)
			return;
		TileLayer2d.computeShift(map, parallaxX, parallaxY);
		Tiles2d.begin(drawnWorld, TileLayer2d.shiftX, TileLayer2d.shiftY);
		var quads = renderer.useQuads(),
			seconds = map.clock(),
			list = tiledLayer.objects;
		for (index in drawnObjects) {
			var object = list[index];
			if (!object.visible || !placeObject(parts, object, seconds))
				continue;
			var image = parts.tileImages[shown];
			var handle = parts.imageHandles[image], texture:Int, color = tint;
			if (handle.toInt() == 0 || handle.resource == null) {
				texture = quads.white();
				color = 0xffff00ff;
			} else
				texture = renderer.useImages().texture(handle);
			for (k in 0...4) {
				var x = cornersX[k], y = cornersY[k];
				Tiles2d.xs[k] = Tiles2d.a * x + Tiles2d.c * y + Tiles2d.tx;
				Tiles2d.ys[k] = Tiles2d.b * x + Tiles2d.d * y + Tiles2d.ty;
			}
			Tiles2d.corners(quads, texture, 0, Tiles2d.flipsOf(object.globalId), parts.tileU0[shown], parts.tileV0[shown], parts.tileU1[shown],
				parts.tileV1[shown], color, drawnOpacity);
		}
	}

	// A tile object's four corners in local units, written by placeObject: its top left, top right, bottom right and bottom left before
	// its turn; and the tile shown.
	static final cornersX = [0., 0, 0, 0];
	static final cornersY = [0., 0, 0, 0];
	static var shown = 0;

	// A tile object's corners placed: its rectangle at its tileset's alignment, `width` by `height` or the tile's size, turned about its
	// place. False for an object whose tile isn't one of the map's.
	static function placeObject(parts:TileMapParts, object:TiledObject, seconds:Float):Bool {
		var id = object.globalId & TiledMap.ID_MASK;
		if (!parts.hasTile(id))
			return false;
		shown = parts.animationFirsts[id] >= 0 ? parts.shownId(id, seconds) : id;
		if (!parts.hasTile(shown))
			return false;
		var w = object.width > 0 ? object.width : parts.tileWidths[id],
			h = object.height > 0 ? object.height : parts.tileHeights[id];
		var left = -parts.tileAnchorX[id] * w,
			top = -parts.tileAnchorY[id] * h;
		var cos = Math.cos(object.rotation), sin = Math.sin(object.rotation);
		for (k in 0...4) {
			var px = k == 1 || k == 2 ? left + w : left,
				py = k >= 2 ? top + h : top;
			cornersX[k] = object.x + px * cos - py * sin;
			cornersY[k] = object.y + px * sin + py * cos;
		}
		return true;
	}

	// Whether a place in local units is within a visible tile object as drawn.
	override function hits(x:Float, y:Float):Bool {
		var parts = map.sync();
		if (parts == null || !parts.drawn)
			return false;
		TileLayer2d.unshift(this, map, parallaxX, parallaxY, x, y);
		x = TileLayer2d.localX;
		y = TileLayer2d.localY;
		var seconds = map.clock(), list = tiledLayer.objects;
		var k = drawnObjects.length;
		while (k-- > 0) {
			var object = list[drawnObjects[k]];
			if (object.visible
				&& placeObject(parts, object, seconds)
				&& helix.gyre.renderer.Pick2d.inQuad(x, y, cornersX[0], cornersY[0], cornersX[3], cornersY[3], cornersX[2], cornersY[2], cornersX[1],
					cornersY[1]))
				return true;
		}
		return false;
	}

	// Each visible tile object's corners through the node's world matrix, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var parts = map.sync();
		if (parts == null || !parts.drawn)
			return drawn;
		for (index in drawnObjects) {
			var object = tiledLayer.objects[index];
			if (!object.visible || !placeObject(parts, object, 0))
				continue;
			for (k in 0...4)
				box.expand(world.a * cornersX[k] + world.c * cornersY[k] + world.tx, world.b * cornersX[k] + world.d * cornersY[k] + world.ty);
			drawn = true;
		}
		return drawn;
	}
}
