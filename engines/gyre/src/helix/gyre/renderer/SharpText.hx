package helix.gyre.renderer;

import haxe.ds.IntMap;
import haxe.ds.ObjectMap;
import haxe.io.Bytes;
import helix.formats.truetype.TrueTypeTables;
import helix.platform.RasterGlyph;
import helix.services.assets.Assets;
import helix.services.fonts.FontData;
import helix.services.fonts.FontKind;
import helix.services.fonts.Fonts;
import helix.services.fonts.Kerning;

/** Loads the TrueType and OpenType fonts, and rasterizes their glyphs again at each size they are drawn at on the screen, so text is sharp
	whatever the window's size, the camera's zoom and the size it is drawn at. A glyph is requested by its first draw at a size, drawn that
	frame from the font's own atlas, and rasterized before the next frame's passes, a few each frame, as a texture isn't written inside a
	pass. The glyphs of every font are on one texture, 512 texels square, doubled when it is full up to 2048. Once it is full at 2048,
	the glyphs that weren't drawn lately are removed. Installed by the first `Resources.loadFontData`. Cribbed from helix-raylib's `ScreenText`. */
@:noCompletion
@:allow(helix.gyre)
class SharpText extends SharpGlyphs {
	// The clear texels between glyphs, and one at the texture's edges, so that filtering one doesn't read its neighbor.
	static inline final GAP = 2;
	static inline final FIRST_SIDE = 512;
	static inline final LARGEST_SIDE = 2048;
	// The largest line height rasterized, in pixels. Text drawn larger is drawn from this size.
	static inline final LARGEST_LINE = 256;
	// The glyphs rasterized before a frame, at most.
	static inline final FRAME_GLYPHS = 32;
	// The frames after which a glyph that isn't drawn may be removed, and those a full texture waits before it is tried again.
	static inline final IDLE_FRAMES = 120;

	final renderer:Renderer;
	final assets:Assets;
	final fonts:Fonts;
	// Each loaded font's file, opened by the rasterizer, and its glyphs.
	final opened = new ObjectMap<FontData, OpenedFont>();
	// The glyphs on the texture, and its rows, each its top, its height and the x its next glyph is placed at.
	final placed:Array<SharpGlyph> = [];
	final rows:Array<Int> = [];
	// The glyphs to rasterize, first requested first.
	final requests:Array<GlyphRequest> = [];
	// The font and the size selected.
	var selected:Null<OpenedFont> = null;
	var selectedLine = 0;
	var selectedGlyphs:Null<IntMap<SharpGlyph>> = null;
	var frame = 0;
	// The frame until which glyphs aren't requested, as the texture is full of glyphs being drawn.
	var fullUntil = 0;

	// The application's, installed by its first TrueType font.
	static function use(application:Application):SharpText {
		var renderer = application.renderer;
		if (renderer.sharpGlyphs == null) {
			var text = new SharpText(renderer, application.useAssets(), application.useFonts());
			renderer.sharpGlyphs = text;
			renderer.starts.push(text.startFrame);
			renderer.restores.push(() -> text.texture = 0);
			application.resources.releaseListeners.push((_, resource) -> text.forget(resource));
			application.resources.replaceListeners.push((_, old) -> text.forget(old));
		}
		return cast renderer.sharpGlyphs;
	}

	function new(renderer:Renderer, assets:Assets, fonts:Fonts) {
		super();
		this.renderer = renderer;
		this.assets = assets;
		this.fonts = fonts;
	}

	// Loads a font at a size: its file read, opened for its glyphs to be rasterized at any size, and rasterized at the one requested.
	// Returns a function that aborts it.
	function load(path:String, size:Int, codepoints:Array<Int>, delivered:FontData->Void, failed:String->Void):Void->Void {
		var abortOpen:Null<Void->Void> = null;
		var abortRead = assets.read(path, bytes -> abortOpen = fonts.openFont(bytes, font -> {
			var raster = fonts.rasterizeOpened(font, size, codepoints);
			var found = [for (g in raster.glyphs) if (g.found) g];
			var data = fonts.packFont(path, FontKind.Coverage, size, raster.ascent, raster.descent, raster.lineGap, found, kernings(bytes, size, found));
			opened.set(data, new OpenedFont(font));
			delivered(data);
		}, failed), failed);
		return () -> {
			abortRead();
			if (abortOpen != null)
				abortOpen();
		};
	}

	// A font's kerning pairs between its glyphs at a size, as the services' Fonts reads them.
	static function kernings(encoded:Bytes, size:Float, glyphs:Array<RasterGlyph>):Array<Kerning> {
		var tables = try new TrueTypeTables(encoded) catch (_:Dynamic) null;
		if (tables == null || !tables.hasKerning)
			return [];
		var scale = tables.scaleFor(size), out:Array<Kerning> = [];
		var indices = [for (g in glyphs) tables.glyphIndex(g.codepoint)];
		for (i in 0...glyphs.length)
			if (tables.canKern(indices[i]))
				for (j in 0...glyphs.length) {
					var amount = tables.kerning(indices[i], indices[j]);
					if (amount != 0)
						out.push({first: glyphs[i].codepoint, second: glyphs[j].codepoint, amount: amount * scale});
				}
		return out;
	}

	// The glyphs of a font released or loaded again removed at the texture's next placing, and its file closed.
	function forget(resource:Null<Any>):Void {
		if (!Std.isOfType(resource, FontData))
			return;
		var data:FontData = resource, font = opened.get(data);
		if (font == null)
			return;
		opened.remove(data);
		font.closed = true;
		for (glyphs in font.lines)
			for (g in glyphs)
				g.drawnFrame = -IDLE_FRAMES;
		if (selected == font)
			selected = null;
		fonts.closeFont(font.font);
	}

	// The line height rasterized for one drawn: whole pixels up to 64, then steps of 4, and of 16 past 128.
	static function lineOf(pixels:Float):Int {
		if (pixels >= LARGEST_LINE)
			return LARGEST_LINE;
		var step = pixels <= 64 ? 1 : pixels <= 128 ? 4 : 16;
		return Math.round(pixels / step) * step;
	}

	override function select(font:FontData, pixels:Float):Bool {
		if (font.kind != FontKind.Coverage)
			return false;
		var from = opened.get(font), line = lineOf(pixels);
		if (from == null || line < 1)
			return false;
		texelPixels = line <= 64 ? 1 : pixels / line;
		if (from == selected && line == selectedLine)
			return true;
		selected = from;
		selectedLine = line;
		selectedGlyphs = from.lines.get(line);
		if (selectedGlyphs == null)
			from.lines.set(line, selectedGlyphs = new IntMap());
		return true;
	}

	override function find(codepoint:Int):Null<SharpGlyph> {
		var g = selectedGlyphs.get(codepoint);
		if (g == null) {
			if (frame < fullUntil)
				return null;
			g = new SharpGlyph();
			selectedGlyphs.set(codepoint, g);
			requests.push(new GlyphRequest(selected, selectedLine, codepoint, g));
		}
		g.drawnFrame = frame;
		return g.ready ? g : null;
	}

	// Before a frame's passes: the texture created again after a lost context, and the first of the glyphs requested rasterized and placed.
	function startFrame():Void {
		frame++;
		if (texture == 0 && placed.length > 0)
			upload();
		if (requests.length == 0)
			return;
		var count = requests.length < FRAME_GLYPHS ? requests.length : FRAME_GLYPHS;
		for (request in requests.splice(0, count))
			if (!request.font.closed)
				rasterize(request);
	}

	// Rasterizes a glyph requested and writes it on the texture. Without room for it, the glyph is requested again by a later draw.
	function rasterize(request:GlyphRequest):Void {
		var g = request.glyph,
			r = fonts.rasterizeOpened(request.font.font, request.line, [request.codepoint]).glyphs[0];
		if (!r.found || r.width == 0 || r.height == 0) {
			g.ready = true;
			return;
		}
		g.width = r.width;
		g.height = r.height;
		g.offsetX = r.offsetX;
		g.offsetY = r.offsetY;
		g.coverage = r.pixels;
		if (texture == 0) {
			side = FIRST_SIDE;
			upload();
		}
		if (place(g)) {
			placed.push(g);
			renderer.graphics.updateTexture(texture, g.x, g.y, g.width, g.height, texels(g));
		} else if (!makeRoom(g)) {
			request.font.lines.get(request.line).remove(request.codepoint);
			fullUntil = frame + IDLE_FRAMES;
			return;
		}
		g.ready = true;
	}

	// Places every glyph again with another one: on a texture twice as large, or without those that weren't drawn lately. Returns false,
	// the texture unchanged but for those removed, when there still isn't room for it.
	function makeRoom(added:SharpGlyph):Bool {
		var grown = side < LARGEST_SIDE;
		if (grown)
			side *= 2;
		else
			removeIdle();
		rows.resize(0);
		var fits = true;
		for (g in placed)
			if (!place(g))
				// The rows are filled in the same order, so this is reached by a removal alone, which leaves room for the rest.
				fits = false;
		fits = fits && place(added);
		if (fits)
			placed.push(added);
		renderer.graphics.disposeTexture(texture);
		upload();
		return fits || (grown && makeRoom(added));
	}

	// The glyphs that weren't drawn lately removed, from their fonts too, so their next draw requests them.
	function removeIdle():Void {
		var kept = 0;
		for (g in placed)
			if (frame - g.drawnFrame < IDLE_FRAMES)
				placed[kept++] = g;
		placed.resize(kept);
		for (font in opened)
			for (glyphs in font.lines)
				for (codepoint => g in glyphs)
					if (g.coverage != null && frame - g.drawnFrame >= IDLE_FRAMES)
						glyphs.remove(codepoint);
	}

	// Places a glyph: in the first row tall enough and not much taller with room remaining, or in a new row below the last. Returns
	// false when there isn't room.
	function place(g:SharpGlyph):Bool {
		var w = g.width + GAP, h = g.height + GAP;
		var at = -1, bottom = 1, i = 0;
		while (i < rows.length) {
			var height = rows[i + 1];
			bottom = rows[i] + height;
			if (at < 0 && height >= h && height <= h + (h >> 2) + 2 && rows[i + 2] + w <= side)
				at = i;
			i += 3;
		}
		if (at < 0) {
			if (bottom + h > side || w + 1 > side)
				return false;
			at = rows.length;
			rows.push(bottom);
			rows.push(h);
			rows.push(1);
		}
		g.x = rows[at + 2];
		g.y = rows[at];
		rows[at + 2] += w;
		return true;
	}

	// The texture created with the glyphs placed: white, their coverage its alpha. The last texel is opaque: place leaves it and its
	// neighbors clear, as each glyph has GAP after it.
	function upload():Void {
		var pixels = Bytes.alloc(side * side * 4);
		for (i in 0...side * side)
			pixels.setInt32(i * 4, 0x00ffffff);
		pixels.setInt32((side * side - 1) * 4, 0xffffffff);
		for (g in placed)
			for (row in 0...g.height)
				for (column in 0...g.width)
					pixels.set(((g.y + row) * side + g.x + column) * 4 + 3, g.coverage.get(row * g.width + column));
		texture = renderer.graphics.createTexture(side, side, [pixels]);
	}

	// A glyph's texels: white, its coverage their alpha.
	static function texels(g:SharpGlyph):Bytes {
		var out = Bytes.alloc(g.width * g.height * 4);
		for (i in 0...g.width * g.height)
			out.setInt32(i * 4, g.coverage.get(i) << 24 | 0xffffff);
		return out;
	}
}

/** A font's file opened by the rasterizer, and its glyphs by the line height they were rasterized at, then by character. */
@:allow(helix.gyre.renderer.SharpText)
private class OpenedFont {
	final font:Int;
	final lines = new IntMap<IntMap<SharpGlyph>>();
	var closed = false;

	function new(font:Int)
		this.font = font;
}

/** A glyph to rasterize: its font, its line height and its character. */
@:allow(helix.gyre.renderer.SharpText)
private class GlyphRequest {
	final font:OpenedFont;
	final line:Int;
	final codepoint:Int;
	final glyph:SharpGlyph;

	function new(font:OpenedFont, line:Int, codepoint:Int, glyph:SharpGlyph) {
		this.font = font;
		this.line = line;
		this.codepoint = codepoint;
		this.glyph = glyph;
	}
}
