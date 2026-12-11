package helix.gyre.collision;

import helix.log.Log;
import helix.math.Trig;

/** The collision shapes of a map's tiles (`SolidTiles2d`), read once for a map's data. */
@:noCompletion
@:access(helix.gyre)
@:allow(helix.gyre)
class TileShapes2d {
	// Each global id's first rectangle, or -1 for a tile solid in its whole cell, and its count of them.
	final firsts:Array<Int> = [];
	final counts:Array<Int> = [];
	// The rectangles, each its middle's place from its tile's top left corner and its half axes, as drawn, 6 values.
	final rectangles:Array<Float> = [];
	// How many cells a tile's rectangles reach past its own, on each side.
	var reachLeft = 0;
	var reachRight = 0;
	var reachUp = 0;
	var reachDown = 0;

	function new(owner:TileMap2d) {
		var map = owner.builtData.map, parts = owner.parts;
		var left = 0., right = 0., up = 0., down = 0., ignored = false;
		for (id in 0...parts.tileImages.length) {
			firsts.push(-1);
			counts.push(0);
			var tile = id > 0 && parts.hasTile(id) ? map.findTile(id) : null;
			if (tile == null)
				continue;
			var width = parts.tileWidths[id], height = parts.tileHeights[id];
			var scaleX = tile.width > 0 ? width / tile.width : 1,
				scaleY = tile.height > 0 ? height / tile.height : 1;
			for (object in tile.objects) {
				if (object.kind != Rectangle) {
					ignored = true;
					continue;
				}
				var w = object.width / 2, h = object.height / 2;
				if (!(w > 0 && h > 0))
					continue;
				var cos = Trig.cos(object.rotation),
					sin = Trig.sin(object.rotation);
				var ux = cos * w * scaleX,
					uy = sin * w * scaleY,
					vx = -sin * h * scaleX,
					vy = cos * h * scaleY;
				var x = object.x * scaleX + ux + vx,
					y = object.y * scaleY + uy + vy;
				if (counts[id]++ == 0)
					firsts[id] = rectangles.length;
				for (value in [x, y, ux, uy, vx, vy])
					rectangles.push(value);
				// How far it reaches out of its tile, however it is flipped.
				var wide = Math.abs(ux) + Math.abs(vx),
					tall = Math.abs(uy) + Math.abs(vy);
				var out = Math.max(Math.max(wide - x, x + wide - width), Math.max(tall - y, y + tall - height));
				if (out < 0)
					out = 0;
				var longest = Math.max(width, height);
				left = Math.max(left, out - parts.tileOffsetX[id]);
				right = Math.max(right, longest + out + parts.tileOffsetX[id] - map.tileWidth);
				up = Math.max(up, longest + out - parts.tileOffsetY[id] - map.tileHeight);
				down = Math.max(down, out + parts.tileOffsetY[id]);
			}
		}
		reachLeft = Math.ceil(left / map.tileWidth);
		reachRight = Math.ceil(right / map.tileWidth);
		reachUp = Math.ceil(up / map.tileHeight);
		reachDown = Math.ceil(down / map.tileHeight);
		if (ignored)
			Log.warn('${owner.builtData.path}: the collision shapes of its tiles that aren\'t rectangles are ignored', "gyre");
	}
}
