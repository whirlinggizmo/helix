package helix.gyre;

import helix.gyre.renderer.DefaultFont;
import helix.gyre.renderer.GpuFonts;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Text;
import helix.gyre.renderer.TextLayout;
import helix.services.fonts.FontData;

/** A label's or a button's text: its font's use counted, laid out only when its text, its font, its size or its wrap width changes. Without a font
	it is drawn in the application's default font, or else in the built-in font at 20 design pixels. After the font's load failed it is drawn in the built-in
	font in magenta, so the failure stands out. While its font loads, it isn't drawn and its size is unchanged. */
@:noCompletion
@:allow(helix.gyre)
class UiText {
	var text(default, set):String;
	var fontHandle(default, set):ResourceHandle<FontData> = ResourceHandle.none;
	var wrapWidth(default, set):Float = 0;
	final layout = new TextLayout();
	// The height of a line from the font's ascent to its descent, in design pixels, or 0 for the font's own.
	var size(default, set):Float = 0;
	// Whether the text, the font, the size or the wrap width changed since the layout.
	var dirty = true;

	function new(text:String) {
		this.text = text;
	}

	function set_text(value:String):String {
		if (value == null)
			value = "";
		if (value != text)
			dirty = true;
		return text = value;
	}

	function set_fontHandle(value:ResourceHandle<FontData>):ResourceHandle<FontData> {
		if (value.toInt() == fontHandle.toInt())
			return fontHandle;
		Resources.beginObjectUse(value);
		var old = fontHandle;
		fontHandle = value;
		Resources.endObjectUse(old);
		dirty = true;
		return value;
	}

	function set_size(value:Float):Float {
		if (value != size)
			dirty = true;
		return size = value;
	}

	function set_wrapWidth(value:Float):Float {
		if (value != wrapWidth)
			dirty = true;
		return wrapWidth = value;
	}

	// The text laid out again when it, its font, the font's data, its size or the wrap width changed. Returns false while the font loads.
	function prepare():Bool {
		var font = DefaultFont.fontOf(fontHandle);
		if (font == null)
			return false;
		if (dirty || layout.font != font) {
			var scale = size > 0 && font.size > 0 ? size / font.size : (font == DefaultFont.font() ? Text.BUILT_IN_SCALE : 1);
			layout.layOut(font, scale, text, wrapWidth);
			dirty = false;
		}
		return true;
	}

	// The text's width: the wrap width when it is set, the widest line's otherwise.
	function width():Float
		return wrapWidth > 0 ? wrapWidth : layout.widest;

	function height():Float
		return layout.height();

	// The lines drawn from a top left in design pixels, each placed across a box's width by alignment (0 left, 1 right).
	function draw(renderer:Renderer, left:Float, top:Float, boxWidth:Float, alignment:Float, color:Int, opacity:Float):Void {
		if (!prepare())
			return;
		var font = layout.font, scale = layout.scale;
		var handle = DefaultFont.handleOf(fontHandle);
		var key = font == DefaultFont.font() ? GpuFonts.BUILT_IN : handle.toInt();
		if (handle.failed)
			color = 0xffff00ff;
		var lineHeight = Text.lineHeight(font, scale);
		for (i in 0...layout.lines.length) {
			var line = layout.lines[i];
			Text.drawLine(renderer, font, key, line, 0, line.length, left + (boxWidth - layout.widths[i]) * alignment, top + i * lineHeight, scale, color,
				opacity);
		}
	}

	// The lines drawn centred in a rectangle in design pixels.
	function drawCentred(renderer:Renderer, left:Float, top:Float, width:Float, height:Float, color:Int, opacity:Float):Void {
		if (!prepare())
			return;
		var w = layout.widest, h = layout.height();
		draw(renderer, Math.round(left + (width - w) / 2), Math.round(top + (height - h) / 2), w, .5, color, opacity);
	}

	// The font's use ended.
	function dispose():Void
		fontHandle = ResourceHandle.none;
}
