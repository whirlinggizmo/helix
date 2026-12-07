package helix.gyre.renderer;

import helix.platform.Sampling;

/** A `UiSkin` drawn as nine slices over a rectangle: its corners at their size, its edges stretched along their length, and its middle
	stretched both ways. A rectangle narrower or shorter than its two edges shrinks them in proportion, as raylib's `DrawTextureNPatch`
	does. A skin's image that loads isn't drawn, and one whose load failed is drawn solid magenta. Cribbed from helix-raylib's
	`RTextureDraws` (its nine-patch). */
@:noCompletion
@:allow(helix.gyre)
class NineSlices {
	// Draws a skin's cell for a state (0 normal, 1 focused, 2 pressed, 3 disabled) over a rectangle in design pixels, multiplied by a
	// color with its alpha multiplied by opacity.
	static function draw(renderer:Renderer, skin:UiSkin, state:Int, left:Float, top:Float, right:Float, bottom:Float, color:Int, opacity:Float):Void {
		if (right <= left || bottom <= top)
			return;
		var handle = skin.imageHandle;
		var image = handle.resource;
		if (image == null) {
			if (handle.failed)
				UiPass.fill(renderer, left, top, right, bottom, 0xffff00ff, opacity);
			return;
		}
		var cellHeight = skin.cellHeight > 0 ? skin.cellHeight : image.height;
		var cellTop = skin.cellHeight > 0 ? state * skin.cellHeight : 0;
		var padding = skin.cellPaddings != null && state < skin.cellPaddings.length ? skin.cellPaddings[state] : 0;
		var rows = cellHeight - padding;
		bottom -= padding;
		if (rows <= 0 || bottom <= top)
			return;
		var width = right - left, height = bottom - top;
		var l:Float = skin.left,
			r:Float = skin.right,
			t:Float = skin.top,
			b:Float = skin.bottom;
		// Edges wider than the rectangle shrink in proportion.
		if (l + r > width && l + r > 0) {
			var k = width / (l + r);
			l *= k;
			r *= k;
		}
		if (t + b > height && t + b > 0) {
			var k = height / (t + b);
			t *= k;
			b *= k;
		}
		var texture = renderer.useImages().texture(handle);
		var quads = renderer.useQuads();
		var w = image.width, h = image.height;
		var xs = [left, left + l, right - r, right];
		var us = [0, skin.left / w, (image.width - skin.right) / w, 1];
		var ys = [top, top + t, bottom - b, bottom];
		var vs = [
			cellTop / h,
			(cellTop + skin.top) / h,
			(cellTop + rows - skin.bottom) / h,
			(cellTop + rows) / h
		];
		for (row in 0...3)
			for (column in 0...3)
				if (xs[column + 1] > xs[column] && ys[row + 1] > ys[row])
					quads.add(texture, Sampling.LINEAR, xs[column], ys[row], xs[column + 1], ys[row + 1], us[column], vs[row], us[column + 1], vs[row + 1],
						color, opacity);
	}
}
