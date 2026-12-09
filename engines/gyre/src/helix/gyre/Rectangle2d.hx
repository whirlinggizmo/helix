package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Corners2d;
import helix.gyre.renderer.Renderer;
import helix.math.Matrix3;

/** Represents a rectangle of a color in a 2D layer, filled or outlined: a wall, a paddle, a health bar's back.

	Its size is in the layer's units, and the node's scale multiplies it. The rectangle is placed at its anchor and turns about it. With
	`outlineWidth` above 0, only its outline is drawn, inside its edges. Shapes next to each other in the draw order, and the sprites
	without an image among them, are drawn in one draw, and a rectangle outside the camera's view isn't drawn. */
class Rectangle2d extends Node2d {
	/** Creates a rectangle.

		@param width  Optional. The width, in the layer's units. 0 by default.
		@param height  Optional. The height, in the layer's units. 0 by default.
		@param color  Optional. The color, `0xAARRGGBB`. White by default. */
	public function new(width:Float = 0, height:Float = 0, color:Int = 0xffffffff) {
		super();
		drawsQuad = true;
		this.width = width;
		this.height = height;
		this.color = color;
	}

	/** Gets or sets the width, in the layer's units. A negative value is clamped to 0, which isn't drawn. */
	public var width(default, set):Float = 0;

	/** Gets or sets the height, in the layer's units. A negative value is clamped to 0, which isn't drawn. */
	public var height(default, set):Float = 0;

	/** Gets or sets the color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the width of the outline, in the layer's units, drawn inside the rectangle's edges. 0 by default, which fills the
		rectangle. A negative value is clamped to 0, and an outline at least half as wide as the rectangle's shorter side fills it. */
	public var outlineWidth(default, set):Float = 0;

	/** Gets or sets the anchor, the point of the rectangle placed at the node's position and turned about, from 0 to 1 across its width,
		clamped. 0.5 by default, the middle. 0 is the left edge. */
	public var anchorX(default, set):Float = .5;

	/** Gets or sets the anchor, the point of the rectangle placed at the node's position and turned about, from 0 to 1 down its height,
		clamped. 0.5 by default, the middle. 0 is the top edge. */
	public var anchorY(default, set):Float = .5;

	function set_width(value:Float):Float
		return width = value > 0 ? value : 0;

	function set_height(value:Float):Float
		return height = value > 0 ? value : 0;

	function set_outlineWidth(value:Float):Float
		return outlineWidth = value > 0 ? value : 0;

	function set_anchorX(value:Float):Float
		return anchorX = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_anchorY(value:Float):Float
		return anchorY = value > 0 ? (value < 1 ? value : 1) : 0;

	// The rectangle's quad, or its outline's four, through the node's drawn world and the camera's view.
	override function drawQuads(renderer:Renderer):Void {
		var w = width, h = height;
		if (w <= 0 || h <= 0)
			return;
		var left = -anchorX * w,
			top = -anchorY * h,
			right = left + w,
			bottom = top + h;
		Corners2d.place(drawnWorld);
		if (!Corners2d.reaches(left, top, right, bottom))
			return;
		var quads = renderer.useQuads();
		var t = outlineWidth;
		if (t <= 0 || t * 2 >= Math.min(w, h)) {
			Corners2d.fill(quads, left, top, left, bottom, right, bottom, right, top, color, drawnOpacity);
			return;
		}
		// The top and bottom edges across the whole width, then the left and right between them.
		Corners2d.fill(quads, left, top, left, top + t, right, top + t, right, top, color, drawnOpacity);
		Corners2d.fill(quads, left, bottom - t, left, bottom, right, bottom, right, bottom - t, color, drawnOpacity);
		Corners2d.fill(quads, left, top + t, left, bottom - t, left + t, bottom - t, left + t, top + t, color, drawnOpacity);
		Corners2d.fill(quads, right - t, top + t, right - t, bottom - t, right, bottom - t, right, top + t, color, drawnOpacity);
	}

	// Whether a place in local units is within the rectangle, or within its outline when the outline doesn't fill it.
	override function hits(x:Float, y:Float):Bool {
		var w = width, h = height;
		if (w <= 0 || h <= 0)
			return false;
		var left = -anchorX * w,
			top = -anchorY * h,
			right = left + w,
			bottom = top + h;
		if (!helix.gyre.renderer.Pick2d.within(x, y, left, top, right, bottom))
			return false;
		var t = outlineWidth;
		return t <= 0 || t * 2 >= Math.min(w, h) || !helix.gyre.renderer.Pick2d.within(x, y, left + t, top + t, right - t, bottom - t);
	}

	// The rectangle's four corners through the node's world matrix, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var w = width, h = height;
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
}
