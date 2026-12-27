package helix.gyre;

import helix.geometry.Aabb2d;
import helix.gyre.renderer.Corners2d;
import helix.gyre.renderer.DefaultFont;
import helix.gyre.renderer.GpuFonts;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Text;
import helix.math.Matrix3;
import helix.platform.Sampling;
import helix.services.fonts.FontData;
import helix.services.fonts.FontKind;
import helix.services.fonts.Glyph;

/** Represents one or more lines of text in a 2D layer: a name over a character, a damage number, a sign.

	The text is laid out in a box, as a `UiLabel` is: lines are broken at line breaks and, with a wrap width, wrapped between words, a
	word wider than the wrap width broken between its characters, and each line placed across the box by `alignment`. A character the
	font lacks is drawn as its `?`. The box is placed at its anchor and turns about it, its sizes in the layer's units, which the node's
	scale multiplies. The text is laid out again only when its text, its font, its size or its wrap width changes, and not when it moves.

	The text is scaled by `size`, the node's scale and the camera's zoom. A TrueType font (`Resources.loadFontData`) is sharp at any scale,
	unless its node is stretched, as its glyphs are rasterized at the size they are drawn at. A distance-field font is sharp at any scale, and the built-in font's
	pixels stay sharp squares. Another baked font is sharpest at the size it was baked at. Texts of one font next to each other in the draw order are drawn in one draw, and a text outside the camera's
	view isn't drawn.

	The text uses its font's resource while the font is assigned, and the use ends when the text is disposed. While its font loads, the
	text isn't drawn and its size is 0. After the font's load failed, the text is drawn in the built-in font in magenta. */
class Text2d extends Node2d {
	/** Creates a text.

		@param text  The text.
		@param fontHandle  Optional. The font's handle, from `Resources.loadBmFontData` or `loadFontData`. The application's
			`defaultFontHandle` is used when omitted. */
	public function new(text:String, ?fontHandle:ResourceHandle<FontData>) {
		super();
		drawsQuad = true;
		this.text = text;
		if (fontHandle != null)
			this.fontHandle = fontHandle;
	}

	/** Gets or sets the text. A new line is started at each line break. Null is replaced by an empty string. */
	public var text(default, set):String = "";

	/** Gets or sets the font, or `ResourceHandle.none` for the application's `defaultFontHandle`. The text retains it. */
	public var fontHandle(default, set):ResourceHandle<FontData> = ResourceHandle.none;

	/** Gets or sets the height of a line from the font's ascent to its descent, in the layer's units. 0 by default, which draws the font
		at the size it was created at, and the built-in font 20 units high. A negative value is clamped to 0. */
	public var size(default, set):Float = 0;

	/** Gets or sets the text's color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the width that text is wrapped at, in the layer's units. 0 by default. At 0, text isn't wrapped. A negative value is
		clamped to 0. */
	public var wrapWidth(default, set):Float = 0;

	/** Gets or sets where each line is placed across the box's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the right.
		0 by default. */
	public var alignment(default, set):Float = 0;

	/** Gets or sets the anchor, the point of the text's box placed at the node's position and turned about, from 0 to 1 across its width,
		clamped. 0.5 by default, the middle. 0 is the left edge. */
	public var anchorX(default, set):Float = .5;

	/** Gets or sets the anchor, the point of the text's box placed at the node's position and turned about, from 0 to 1 down its height,
		clamped. 0.5 by default, the middle. 0 is the top edge. */
	public var anchorY(default, set):Float = .5;

	/** Gets the width of the text's box, in the layer's units: the wrap width when it is set, the widest line's otherwise. 0 while the
		font loads. */
	public var width(get, never):Float;

	/** Gets the height of the text's box, in the layer's units: from the first line's top to the last line's bottom. 0 while the font
		loads. */
	public var height(get, never):Float;

	// The text's characters and their count, read again when it is laid out.
	final codes:Array<Int> = [];
	var codeCount = 0;
	// The lines laid out, each the characters from its start to its end, its width and their count, and the widest line's width.
	final lineStarts:Array<Int> = [];
	final lineEnds:Array<Int> = [];
	final lineWidths:Array<Float> = [];
	var lineCount = 0;
	var widest = 0.;
	// The font and the scale the text was laid out in, and whether the text, the font, the size or the wrap width changed since.
	var laidFont:Null<FontData> = null;
	var laidScale = 1.;
	var dirty = true;

	function set_text(value:String):String {
		if (refused("text"))
			return text;
		if (value == null)
			value = "";
		if (value != text)
			dirty = true;
		return text = value;
	}

	function set_fontHandle(value:ResourceHandle<FontData>):ResourceHandle<FontData> {
		if (refused("fontHandle") || value.toInt() == fontHandle.toInt())
			return fontHandle;
		Resources.beginObjectUse(value);
		var old = fontHandle;
		fontHandle = value;
		Resources.endObjectUse(old);
		dirty = true;
		return value;
	}

	function set_size(value:Float):Float {
		value = value > 0 ? value : 0;
		if (value != size)
			dirty = true;
		return size = value;
	}

	function set_wrapWidth(value:Float):Float {
		value = value > 0 ? value : 0;
		if (value != wrapWidth)
			dirty = true;
		return wrapWidth = value;
	}

	function set_alignment(value:Float):Float
		return alignment = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_anchorX(value:Float):Float
		return anchorX = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_anchorY(value:Float):Float
		return anchorY = value > 0 ? (value < 1 ? value : 1) : 0;

	function get_width():Float
		return prepare() ? boxWidth() : 0;

	function get_height():Float
		return prepare() ? Text.heightOf(laidFont, lineCount, laidScale) : 0;

	// The font drawn: its own or the application's default once ready, the built-in font without either or after the load failed, and null
	// while it loads.
	inline function font():Null<FontData>
		return DefaultFont.fontOf(fontHandle);

	// The box's width once laid out.
	inline function boxWidth():Float
		return wrapWidth > 0 ? wrapWidth : widest;

	// The text laid out again when it, its font, the font's data, its size or the wrap width changed. Returns false while the font loads.
	function prepare():Bool {
		var font = font();
		if (font == null)
			return false;
		var scale = size > 0 && font.size > 0 ? size / font.size : (font == DefaultFont.font() ? Text.BUILT_IN_SCALE : 1);
		if (dirty || laidFont != font || laidScale != scale)
			layOut(font, scale);
		return true;
	}

	// The text's characters read, then its lines: broken at line breaks, wrapped between words past the wrap width when it is set, a word
	// wider than the wrap width broken between its characters, a line's spaces at its end not counted in its width. Written into the
	// text's arrays, which grow only, so laying out a text again doesn't allocate once they have room.
	function layOut(font:FontData, scale:Float):Void {
		laidFont = font;
		laidScale = scale;
		dirty = false;
		codeCount = 0;
		for (c in new haxe.iterators.StringIteratorUnicode(text)) {
			if (codeCount < codes.length)
				codes[codeCount] = c;
			else
				codes.push(c);
			codeCount++;
		}
		lineCount = 0;
		widest = 0;
		var start = 0;
		while (true) {
			var end = start;
			while (end < codeCount && codes[end] != "\n".code)
				end++;
			if (wrapWidth <= 0)
				addLine(start, end);
			else
				wrap(start, end);
			if (end >= codeCount)
				break;
			start = end + 1;
		}
	}

	// A paragraph's characters, from start to end, wrapped into lines at the wrap width, as UiLabel's layout wraps them.
	function wrap(start:Int, end:Int):Void {
		var lineStart = start, i = start;
		while (i < end) {
			// The next word, with the spaces before it.
			var wordStart = i;
			while (i < end && codes[i] == " ".code)
				i++;
			while (i < end && codes[i] != " ".code)
				i++;
			if (lineStart != wordStart && measure(lineStart, i) > wrapWidth) {
				addLine(lineStart, wordStart);
				lineStart = wordStart;
				while (lineStart < i && codes[lineStart] == " ".code)
					lineStart++;
			}
			// A word wider than the width, broken between its characters.
			while (i - lineStart > 1 && measure(lineStart, i) > wrapWidth) {
				var cut = i - 1;
				while (cut > lineStart + 1 && measure(lineStart, cut) > wrapWidth)
					cut--;
				addLine(lineStart, cut);
				lineStart = cut;
			}
		}
		addLine(lineStart, end);
	}

	// The width of the characters from start to end, the spaces at the end not counted.
	function measure(start:Int, end:Int):Float {
		while (end > start && codes[end - 1] == " ".code)
			end--;
		return Text.widthOf(laidFont, codes, start, end, laidScale);
	}

	function addLine(start:Int, end:Int):Void {
		var width = measure(start, end);
		if (lineCount < lineStarts.length) {
			lineStarts[lineCount] = start;
			lineEnds[lineCount] = end;
			lineWidths[lineCount] = width;
		} else {
			lineStarts.push(start);
			lineEnds.push(end);
			lineWidths.push(width);
		}
		lineCount++;
		if (width > widest)
			widest = width;
	}

	// The glyphs written through the node's drawn world and the camera's view, each line placed across the box by the alignment, when
	// the box reaches into the view. A hard-edged font is sampled nearest, and a distance-field font drawn through its program.
	override function drawQuads(renderer:Renderer):Void {
		if (!prepare() || codeCount == 0)
			return;
		var font = laidFont, scale = laidScale;
		var boxWidth = boxWidth(),
			boxHeight = Text.heightOf(font, lineCount, scale);
		var left = -anchorX * boxWidth, top = -anchorY * boxHeight;
		Corners2d.place(drawnWorld);
		if (!Corners2d.reaches(left, top, left + boxWidth, top + boxHeight))
			return;
		var quads = renderer.useQuads();
		var handle = DefaultFont.handleOf(fontHandle),
			builtIn = font == DefaultFont.font();
		var texture = renderer.useFonts().texture(builtIn ? GpuFonts.BUILT_IN : handle.toInt(), font);
		var sampling = font.kind == FontKind.Bitmap ? Sampling.NEAREST : Sampling.LINEAR,
			programIndex = font.kind == FontKind.Distance ? 1 : 0;
		var drawnColor = handle.failed ? 0xffff00ff : color;
		var atlasWidth = font.atlas.width, atlasHeight = font.atlas.height;
		var lineHeight = Text.lineHeight(font, scale);
		// The glyphs as rasterized at their size on the screen, for a TrueType font whose text isn't stretched: a texel's size in the
		// text's units, and whether the text is upright, so each glyph is placed on whole pixels.
		// A glyph that isn't is drawn with the clear texels around it, so its edges are filtered.
		var sharp = renderer.sharpGlyphs, unit = 0., upright = false, edge = 0;
		var zoom = Math.sqrt(Corners2d.a * Corners2d.a + Corners2d.b * Corners2d.b);
		if (sharp != null && zoom > 0) {
			var pixels = quads.measureView(renderer) * zoom;
			var down = Math.sqrt(Corners2d.c * Corners2d.c + Corners2d.d * Corners2d.d);
			if (pixels > 0 && Math.abs(down - zoom) <= zoom * .02 && sharp.select(font, font.size * scale * pixels)) {
				unit = sharp.texelPixels / pixels;
				upright = Corners2d.b == 0 && Corners2d.c == 0 && Corners2d.a > 0 && Corners2d.d > 0;
				edge = upright && sharp.texelPixels == 1 ? 0 : 1;
			}
		}
		for (line in 0...lineCount) {
			var baseline = top + line * lineHeight + font.ascent * scale;
			var pen = left + (boxWidth - lineWidths[line]) * alignment;
			var last:Null<Glyph> = null;
			for (k in lineStarts[line]...lineEnds[line]) {
				var g = Text.glyphFor(font, codes[k]);
				if (g == null)
					continue;
				if (last != null)
					pen += font.getKerning(last.codepoint, g.codepoint) * scale;
				var s = unit > 0 ? sharp.find(g.codepoint) : null;
				if (s != null) {
					if (s.width > 0) {
						var x0 = pen + s.offsetX * unit,
							y0 = baseline + s.offsetY * unit,
							side = sharp.side;
						if (upright) {
							x0 = (quads.snapX(x0 * Corners2d.a + Corners2d.tx) - Corners2d.tx) / Corners2d.a;
							y0 = (quads.snapY(y0 * Corners2d.d + Corners2d.ty) - Corners2d.ty) / Corners2d.d;
						}
						Corners2d.region(quads, sharp.texture, Sampling.LINEAR, 0, x0
							- edge * unit, y0
							- edge * unit, x0
							+ (s.width + edge) * unit,
							y0
							+ (s.height + edge) * unit, (s.x - edge) / side, (s.y - edge) / side, (s.x + s.width + edge) / side,
							(s.y + s.height + edge) / side, drawnColor, drawnOpacity);
					}
				} else if (g.width > 0 && g.height > 0) {
					var x0 = pen + g.offsetX * scale,
						y0 = baseline + g.offsetY * scale;
					Corners2d.region(quads, texture, sampling, programIndex, x0, y0, x0 + g.width * scale, y0 + g.height * scale, g.x / atlasWidth,
						g.y / atlasHeight, (g.x + g.width) / atlasWidth, (g.y + g.height) / atlasHeight, drawnColor, drawnOpacity);
				}
				pen += g.advance * scale;
				last = g;
			}
		}
	}

	// Whether a place in local units is within the text's box. A text without characters, or whose font loads, isn't drawn.
	override function hits(x:Float, y:Float):Bool {
		if (!prepare() || codeCount == 0)
			return false;
		var w = boxWidth(), h = Text.heightOf(laidFont, lineCount, laidScale);
		var left = -anchorX * w, top = -anchorY * h;
		return helix.gyre.renderer.Pick2d.within(x, y, left, top, left + w, top + h);
	}

	// The box's four corners through the node's world matrix, added to the subtree's box. A text without characters, or whose font
	// loads, doesn't add any.
	override function addBounds(world:Matrix3, box:Aabb2d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		if (!prepare() || codeCount == 0)
			return drawn;
		var w = boxWidth(), h = Text.heightOf(laidFont, lineCount, laidScale);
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

	// The text's use of its font ended with the node.
	override function disposeTree():Void {
		super.disposeTree();
		fontHandle = ResourceHandle.none;
	}
}
