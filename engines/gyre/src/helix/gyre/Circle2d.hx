package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Corners2d;
import helix.gyre.renderer.Renderer;
import helix.math.Matrix3;

/** Represents a circle of a color in a 2D layer, filled or outlined: a ball, a coin, a range shown around a tower.

	Its radius is in the layer's units, and the node's scale multiplies it: a scale that differs across and down draws an ellipse. The
	circle is placed at its middle. With `outlineWidth` above 0, only its outline is drawn, inside its radius. Its edge is drawn as
	straight segments, as many as retain the edge within a quarter of a design pixel of the circle as drawn under the camera's zoom, from
	16 to 256. Shapes next to each other in the draw order, and the sprites without an image among them,
	are drawn in one draw, and a circle outside the camera's view isn't drawn. */
class Circle2d extends Node2d {
	/** Creates a circle.

		@param radius  Optional. The radius, in the layer's units. 0 by default.
		@param color  Optional. The color, `0xAARRGGBB`. White by default. */
	public function new(radius:Float = 0, color:Int = 0xffffffff) {
		super();
		drawsQuad = true;
		this.radius = radius;
		this.color = color;
	}

	/** Gets or sets the radius, in the layer's units. A negative value is clamped to 0, which isn't drawn. */
	public var radius(default, set):Float = 0;

	/** Gets or sets the color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the width of the outline, in the layer's units, drawn inside the circle's radius. 0 by default, which fills the
		circle. A negative value is clamped to 0, and an outline at least as wide as the radius fills the circle. */
	public var outlineWidth(default, set):Float = 0;

	// The most a segment's chord departs from the circle, in design pixels, and the fewest and most segments.
	static inline final DEPARTURE = .25;
	static inline final MIN_SEGMENTS = 16;
	static inline final MAX_SEGMENTS = 256;

	function set_radius(value:Float):Float
		return radius = value > 0 ? value : 0;

	function set_outlineWidth(value:Float):Float
		return outlineWidth = value > 0 ? value : 0;

	// The segments of a circle drawn at a radius in design pixels: the fewest whose chords depart from it by DEPARTURE at most, an even
	// count, so a filled circle is a quad for two segments.
	static function segmentsFor(radiusPixels:Float):Int {
		if (radiusPixels <= DEPARTURE)
			return MIN_SEGMENTS;
		var ratio = 1 - DEPARTURE / radiusPixels;
		var turn = Math.acos(2 * ratio * ratio - 1);
		var count = turn > 0 ? Math.ceil(Math.PI * 2 / turn) : MAX_SEGMENTS;
		if (count < MIN_SEGMENTS)
			count = MIN_SEGMENTS;
		if (count > MAX_SEGMENTS)
			count = MAX_SEGMENTS;
		return count + (count & 1);
	}

	// The circle's quads through the node's drawn world and the camera's view: filled, a quad for two segments, the triangles of the
	// middle and each segment; outlined, a quad for each segment between the radius and the radius less the outline's width. Each point
	// is the one before turned by a segment, and the last is the first.
	override function drawQuads(renderer:Renderer):Void {
		var r = radius;
		if (r <= 0)
			return;
		Corners2d.place(drawnWorld);
		if (!Corners2d.reaches(-r, -r, r, r))
			return;
		var quads = renderer.useQuads();
		var count = segmentsFor(r * Corners2d.unitPixels());
		var step = Math.PI * 2 / count;
		var cos = Math.cos(step), sin = Math.sin(step);
		var x = r, y = 0.;
		var inner = outlineWidth < r ? (r - outlineWidth) / r : 0.;
		if (outlineWidth <= 0 || inner <= 0) {
			var i = 0;
			while (i < count) {
				var x1 = x * cos - y * sin, y1 = x * sin + y * cos;
				var x2 = i + 2 >= count ? r : x1 * cos - y1 * sin,
					y2 = i + 2 >= count ? 0. : x1 * sin + y1 * cos;
				Corners2d.fill(quads, 0, 0, x, y, x1, y1, x2, y2, color, drawnOpacity);
				x = x2;
				y = y2;
				i += 2;
			}
			return;
		}
		for (i in 0...count) {
			var x1 = i + 1 >= count ? r : x * cos - y * sin,
				y1 = i + 1 >= count ? 0. : x * sin + y * cos;
			Corners2d.fill(quads, x, y, x * inner, y * inner, x1 * inner, y1 * inner, x1, y1, color, drawnOpacity);
			x = x1;
			y = y1;
		}
	}

	// Whether a place in local units is within the radius, and outside the radius less the outline's width when the outline doesn't fill
	// the circle. The circle is tested, not the segments it is drawn as.
	override function hits(x:Float, y:Float):Bool {
		var r = radius;
		var squared = x * x + y * y;
		if (r <= 0 || squared > r * r)
			return false;
		var inner = r - outlineWidth;
		return outlineWidth <= 0 || inner <= 0 || squared >= inner * inner;
	}

	// The circle's box through the node's world matrix: the ellipse a scale or a turn draws, added to the subtree's box.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var r = radius;
		if (r <= 0)
			return drawn;
		var halfWidth = r * Math.sqrt(world.a * world.a + world.c * world.c),
			halfHeight = r * Math.sqrt(world.b * world.b + world.d * world.d);
		box.expand(world.tx - halfWidth, world.ty - halfHeight);
		box.expand(world.tx + halfWidth, world.ty + halfHeight);
		return true;
	}
}
