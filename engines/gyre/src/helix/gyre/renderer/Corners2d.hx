package helix.gyre.renderer;

import helix.math.Matrix3;
import helix.platform.Sampling;

/** The quads of a 2D layer's shapes and texts: their corners in a node's local units, placed through the node's drawn world and the
	camera's view the walk computed (`Walk2d`) into design pixels, and written into the quad batch. A shape's quads are of the batch's
	white texture by alpha, so shapes next to each other in the draw order, and the sprites without an image among them, are one run. A
	node whose box doesn't reach into the window's visible area isn't written. Linked by the first shape or text drawn, so an application
	of sprites alone doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class Corners2d {
	// The matrix from a node's local units to design pixels, composed by place.
	static var a = 1.;
	static var b = 0.;
	static var c = 0.;
	static var d = 1.;
	static var tx = 0.;
	static var ty = 0.;

	// The node's drawn world composed with the camera's view: what the corners written next are placed through.
	static function place(world:Matrix3):Void {
		var wa = world.a, wb = world.b, wc = world.c, wd = world.d, wx = world.tx, wy = world.ty;
		a = Walk2d.viewA * wa + Walk2d.viewC * wb;
		b = Walk2d.viewB * wa + Walk2d.viewD * wb;
		c = Walk2d.viewA * wc + Walk2d.viewC * wd;
		d = Walk2d.viewB * wc + Walk2d.viewD * wd;
		tx = Walk2d.viewA * wx + Walk2d.viewC * wy + Walk2d.viewTx;
		ty = Walk2d.viewB * wx + Walk2d.viewD * wy + Walk2d.viewTy;
	}

	// Whether a box in local units, from left, top to right, bottom, reaches into the window's visible area once placed.
	static function reaches(left:Float, top:Float, right:Float, bottom:Float):Bool {
		var ax = a * left + c * top + tx, ay = b * left + d * top + ty;
		var bx = a * left + c * bottom + tx, by = b * left + d * bottom + ty;
		var cx = a * right + c * bottom + tx, cy = b * right + d * bottom + ty;
		var dx = a * right + c * top + tx, dy = b * right + d * top + ty;
		var minX = Math.min(Math.min(ax, bx), Math.min(cx, dx)),
			maxX = Math.max(Math.max(ax, bx), Math.max(cx, dx));
		var minY = Math.min(Math.min(ay, by), Math.min(cy, dy)),
			maxY = Math.max(Math.max(ay, by), Math.max(cy, dy));
		return maxX > Walk2d.visibleX
			&& minX < Walk2d.visibleX + Walk2d.visibleWidth
			&& maxY > Walk2d.visibleY
			&& minY < Walk2d.visibleY + Walk2d.visibleHeight;
	}

	// The design pixels a local unit is drawn across, along the longer of the node's two axes as placed.
	static function unitPixels():Float
		return Math.max(Math.sqrt(a * a + b * b), Math.sqrt(c * c + d * d));

	// A quad of a color, its four corners in local units in order around it: the triangles of the first three corners and of the first,
	// third and fourth.
	static function fill(quads:QuadBatch, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float, dy:Float, color:Int, opacity:Float):Void
		quads.addCorners(quads.white(), 0, a * ax
			+ c * ay
			+ tx, b * ax
			+ d * ay
			+ ty, a * bx
			+ c * by
			+ tx, b * bx
			+ d * by
			+ ty, a * cx
			+ c * cy
			+ tx,
			b * cx
			+ d * cy
			+ ty, a * dx
			+ c * dy
			+ tx, b * dx
			+ d * dy
			+ ty, 0, 0, 1, 1, color, opacity);

	// A triangle of a color, its corners in local units: a quad whose last two corners are the same.
	static inline function triangle(quads:QuadBatch, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, color:Int, opacity:Float):Void
		fill(quads, ax, ay, bx, by, cx, cy, cx, cy, color, opacity);

	// A rectangle of a texture's region in local units, from left, top to right, bottom, sampled and drawn through a program (0 by alpha,
	// 1 the distance field's): a text's glyph.
	static function region(quads:QuadBatch, texture:Int, sampling:Sampling, programIndex:Int, left:Float, top:Float, right:Float, bottom:Float, u0:Float,
			v0:Float, u1:Float, v1:Float, color:Int, opacity:Float):Void
		quads.addSampledCorners(texture, sampling, programIndex, a * left
			+ c * top
			+ tx, b * left
			+ d * top
			+ ty, a * left
			+ c * bottom
			+ tx,
			b * left
			+ d * bottom
			+ ty, a * right
			+ c * bottom
			+ tx, b * right
			+ d * bottom
			+ ty, a * right
			+ c * top
			+ tx, b * right
			+ d * top
			+ ty, u0, v0,
			u1, v1, color, opacity);
}
