package helix.gyre.renderer;

/** The failed-load screen: when a scene isn't entered because a resource its preload requested failed to load, a dark panel at the top
	left of the visible area lists each asset's path and reason, wrapped between words to the visible width, in the built-in font, over the current scene, or over the
	background before the first scene. The lines are retained until the next `changeScene`. Installed when the application sets
	`Application.failedLoadsDisplayed`, which alone names it. Cribbed from helix-legacy's `scene/LoadingScreen` (its failures' lines). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class FailedLoads {
	// The panel's margin from the visible area's corner and its padding around the lines, in design pixels.
	static inline final MARGIN = 8;
	static inline final PADDING = 8;
	static inline final PANEL = 0xe0101010;
	static inline final TEXT = 0xffffffff;

	// Installs the screen in an application's renderer, called when failedLoadsDisplayed is set.
	static function install(application:Application):Void {
		var renderer = application.renderer;
		if (renderer.drawFailures == null)
			renderer.drawFailures = () -> draw(application);
	}

	// The panel and its lines, laid out in the visible area of the design size and drawn over the viewport the screen fits it to.
	static function draw(application:Application):Void {
		var lines = application.failedLoads;
		if (lines.length == 0)
			return;
		var renderer = application.renderer, window = application.window;
		var viewportHeight = window.viewportHeight;
		renderer.graphics.applyViewport(window.viewportX, renderer.frameHeight - window.viewportY - viewportHeight, window.viewportWidth, viewportHeight);
		var quads = renderer.useQuads();
		quads.begin(window.visibleX, window.visibleY, window.visibleWidth, window.visibleHeight);
		var font = DefaultFont.font(), scale = Text.BUILT_IN_SCALE;
		var codes = [];
		for (line in lines)
			wrap(font, Text.codes(line), window.visibleWidth - 2 * (MARGIN + PADDING), scale, codes);
		var widest = 0.;
		for (c in codes)
			widest = Math.max(widest, Text.widthOf(font, c, 0, c.length, scale));
		var left = window.visibleX + MARGIN, top = window.visibleY + MARGIN;
		UiPass.fill(renderer, left, top, left + widest + 2 * PADDING, top + Text.heightOf(font, codes.length, scale) + 2 * PADDING, PANEL, 1);
		for (i in 0...codes.length)
			Text.drawLine(renderer, font, GpuFonts.BUILT_IN, codes[i], 0, codes[i].length, left
				+ PADDING, top
				+ PADDING
				+ i * Text.lineHeight(font, scale),
				scale, TEXT, 1);
		quads.flush();
	}

	// A line's characters broken between words, or between characters for a word wider than the width, into lines that fit it.
	static function wrap(font:helix.services.fonts.FontData, line:Array<Int>, width:Float, scale:Float, out:Array<Array<Int>>):Void {
		var start = 0;
		while (start < line.length) {
			var end = start, fits = start;
			while (end < line.length) {
				end++;
				if (Text.widthOf(font, line, start, end, scale) > width)
					break;
				if (end == line.length || line[end] == 32)
					fits = end;
			}
			if (end == line.length && Text.widthOf(font, line, start, end, scale) <= width)
				fits = end;
			if (fits == start)
				fits = Std.int(Math.max(start + 1, end - 1));
			out.push(line.slice(start, fits));
			start = fits;
			while (start < line.length && line[start] == 32)
				start++;
		}
	}
}
