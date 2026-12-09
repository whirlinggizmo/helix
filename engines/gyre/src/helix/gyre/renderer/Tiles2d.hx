package helix.gyre.renderer;

import helix.formats.tiled.TiledMap;
import helix.math.Matrix3;
import helix.platform.Sampling;

/** A tile map's quads (`TileLayer2d`, `ObjectLayer2d`, `ImageLayer2d`): a node's drawn world and a parallax shift composed with the
	camera's view once for the node (`begin`), the visible part of the node's local units (`computeVisible`), and each tile's quad written
	into the quad batch through it, flipped as its global id's bits state, sampled nearest so a tile's pixels stay sharp. A quad outside the
	window's visible area isn't written. */
@:noCompletion
@:allow(helix.gyre)
class Tiles2d {
	// The matrix from the node's local units to design pixels, composed by begin.
	static var a = 1.;
	static var b = 0.;
	static var c = 0.;
	static var d = 1.;
	static var tx = 0.;
	static var ty = 0.;

	// The visible area in the node's local units, computed by computeVisible.
	static var visibleLeft = 0.;
	static var visibleTop = 0.;
	static var visibleRight = 0.;
	static var visibleBottom = 0.;

	// For each of the eight flips (the diagonal 1, horizontal 2 and vertical 4), the corner of the drawn rectangle each corner of the
	// tile's region is drawn at, the region's in the quad batch's order (its top left, bottom left, bottom right, top right) and the
	// rectangle's numbered 0 top left, 1 top right, 2 bottom right, 3 bottom left. The diagonal flip is applied first, then the
	// horizontal, then the vertical, as Tiled draws them.
	static final CORNERS:Array<Int> = {
		var table = [];
		for (flips in 0...8) {
			var at = (flips & 1) != 0 ? [0, 1, 2, 3] : [0, 3, 2, 1];
			for (k in 0...4) {
				var corner = at[k];
				if ((flips & 2) != 0)
					corner = [1, 0, 3, 2][corner];
				if ((flips & 4) != 0)
					corner = [3, 2, 1, 0][corner];
				table.push(corner);
			}
		}
		table;
	};

	// The rectangle's corners in the quad batch's order, numbered as CORNERS numbers them: its top left, bottom left, bottom right and
	// top right.
	static final WINDING = [0, 3, 2, 1];

	// The same flips drawn without mirroring the quad's corners, as a GPU's triangles retain their winding: for each, the turn (the
	// corner along WINDING the quad's first corner is drawn at) and whether the region's u (1) and v (2) are swapped. Found from CORNERS.
	static final TURNS:Array<Int> = {
		var table = [];
		// Each region corner's u and v, in the quad batch's order.
		var us = [0, 0, 1, 1], vs = [0, 1, 1, 0];
		for (flips in 0...8) {
			var found = false;
			for (turn in 0...4)
				for (swaps in 0...4) {
					var matches = !found;
					for (k in 0...4) {
						// The corner of the rectangle the quad's corner k is drawn at, and the region corner required there.
						var corner = WINDING[(turn + k) % 4];
						var wanted = 0;
						while (CORNERS[flips * 4 + wanted] != corner)
							wanted++;
						var u = (swaps & 1) != 0 ? 1 - us[k] : us[k],
							v = (swaps & 2) != 0 ? 1 - vs[k] : vs[k];
						if (us[wanted] != u || vs[wanted] != v)
							matches = false;
					}
					if (matches) {
						found = true;
						table.push(turn);
						table.push(swaps);
					}
				}
		}
		table;
	};

	// The corners' places written by quad, in design pixels.
	static final xs = [0., 0, 0, 0];
	static final ys = [0., 0, 0, 0];

	// Composes a node's drawn world, moved by a shift in the layer's units, with the camera's view the walk computed.
	static function begin(world:Matrix3, shiftX:Float, shiftY:Float):Void {
		var wa = world.a, wb = world.b, wc = world.c, wd = world.d, wx = world.tx + shiftX, wy = world.ty + shiftY;
		a = Walk2d.viewA * wa + Walk2d.viewC * wb;
		b = Walk2d.viewB * wa + Walk2d.viewD * wb;
		c = Walk2d.viewA * wc + Walk2d.viewC * wd;
		d = Walk2d.viewB * wc + Walk2d.viewD * wd;
		tx = Walk2d.viewA * wx + Walk2d.viewC * wy + Walk2d.viewTx;
		ty = Walk2d.viewB * wx + Walk2d.viewD * wy + Walk2d.viewTy;
	}

	// The window's visible area in the node's local units, through the matrix begin composed: the box containing its four corners.
	// False when the matrix doesn't have an inverse.
	static function computeVisible():Bool {
		var determinant = a * d - b * c;
		if (determinant == 0)
			return false;
		var left = Walk2d.visibleX, top = Walk2d.visibleY;
		var right = left + Walk2d.visibleWidth,
			bottom = top + Walk2d.visibleHeight;
		visibleLeft = visibleTop = Math.POSITIVE_INFINITY;
		visibleRight = visibleBottom = Math.NEGATIVE_INFINITY;
		include(left, top, determinant);
		include(right, top, determinant);
		include(right, bottom, determinant);
		include(left, bottom, determinant);
		return true;
	}

	static function include(x:Float, y:Float, determinant:Float):Void {
		var dx = x - tx, dy = y - ty;
		var localX = (d * dx - c * dy) / determinant,
			localY = (a * dy - b * dx) / determinant;
		if (localX < visibleLeft)
			visibleLeft = localX;
		if (localX > visibleRight)
			visibleRight = localX;
		if (localY < visibleTop)
			visibleTop = localY;
		if (localY > visibleBottom)
			visibleBottom = localY;
	}

	// The flips of a global id: the diagonal 1, horizontal 2 and vertical 4.
	static inline function flipsOf(globalId:Int):Int
		return ((globalId & TiledMap.FLIPPED_DIAGONALLY) != 0 ? 1 : 0) | ((globalId & TiledMap.FLIPPED_HORIZONTALLY) != 0 ? 2 : 0) | ((globalId & TiledMap.FLIPPED_VERTICALLY) != 0 ? 4 : 0);

	// A tile's quad written into the quad batch: the rectangle from left, top to right, bottom in the node's local units, through the
	// matrix begin composed, the region u0, v0 to u1, v1 of a texture drawn into it flipped, sampled nearest, multiplied by a color and an
	// opacity. A quad outside the visible area isn't written.
	static function quad(quads:QuadBatch, texture:Int, programIndex:Int, left:Float, top:Float, right:Float, bottom:Float, flips:Int, u0:Float, v0:Float,
			u1:Float, v1:Float, color:Int, opacity:Float):Void {
		xs[0] = a * left + c * top + tx;
		ys[0] = b * left + d * top + ty;
		xs[1] = a * right + c * top + tx;
		ys[1] = b * right + d * top + ty;
		xs[2] = a * right + c * bottom + tx;
		ys[2] = b * right + d * bottom + ty;
		xs[3] = a * left + c * bottom + tx;
		ys[3] = b * left + d * bottom + ty;
		corners(quads, texture, programIndex, flips, u0, v0, u1, v1, color, opacity);
	}

	// A quad written from the corners in xs and ys, the region's corners placed by the flips. A quad outside the visible area isn't
	// written.
	static function corners(quads:QuadBatch, texture:Int, programIndex:Int, flips:Int, u0:Float, v0:Float, u1:Float, v1:Float, color:Int, opacity:Float):Void {
		var minX = xs[0], maxX = xs[0], minY = ys[0], maxY = ys[0];
		for (i in 1...4) {
			var x = xs[i], y = ys[i];
			if (x < minX)
				minX = x;
			if (x > maxX)
				maxX = x;
			if (y < minY)
				minY = y;
			if (y > maxY)
				maxY = y;
		}
		if (maxX <= Walk2d.visibleX
			|| minX >= Walk2d.visibleX + Walk2d.visibleWidth
			|| maxY <= Walk2d.visibleY
			|| minY >= Walk2d.visibleY + Walk2d.visibleHeight)
			return;
		var turn = TURNS[flips * 2], swaps = TURNS[flips * 2 + 1];
		if ((swaps & 1) != 0) {
			var swap = u0;
			u0 = u1;
			u1 = swap;
		}
		if ((swaps & 2) != 0) {
			var swap = v0;
			v0 = v1;
			v1 = swap;
		}
		var p = WINDING[turn],
			q = WINDING[(turn + 1) & 3],
			r = WINDING[(turn + 2) & 3],
			s = WINDING[(turn + 3) & 3];
		quads.addSampledCorners(texture, Sampling.NEAREST, programIndex, xs[p], ys[p], xs[q], ys[q], xs[r], ys[r], xs[s], ys[s], u0, v0, u1, v1, color,
			opacity);
	}
}
