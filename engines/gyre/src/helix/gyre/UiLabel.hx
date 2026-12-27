package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;
import helix.services.fonts.FontData;

/** Represents one or more lines of text. Its size follows its text, unless `wrapWidth` is set.

	The text is laid out again only when its text, its font, its size or its wrap width changes. Lines are broken at line breaks and, with a wrap
	width, wrapped between words, and a word wider than the wrap width is broken between its characters. A character the font lacks is
	drawn as its `?`. The label uses its font's resource while the font is assigned. While its font loads, the label isn't drawn. After
	the font's load failed, the label is drawn in the built-in font in magenta, so the failure stands out. */
class UiLabel extends UiNode {
	/** Creates a label.

		@param text  The text.
		@param fontHandle  Optional. The font's handle, from `Resources.loadBmFontData` or `loadFontData`. The application's `defaultFontHandle` is used
			when omitted. */
	public function new(text:String, ?fontHandle:ResourceHandle<FontData>) {
		super();
		UiPass.install();
		label = new UiText(text);
		if (fontHandle != null)
			label.fontHandle = fontHandle;
	}

	/** Gets or sets the text. A new line is started at each line break. */
	public var text(get, set):String;

	/** Gets or sets the font, or `ResourceHandle.none` for the application's `defaultFontHandle`. The label retains it. */
	public var fontHandle(get, set):ResourceHandle<FontData>;

	/** Gets or sets the height of a line from the font's ascent to its descent, in design pixels. 0 by default, which draws the font at the
		size it was created at, and the built-in font 20 design pixels high. A negative value is clamped to 0. A TrueType font
		(`Resources.loadFontData`) is sharp at any size, so one font is loaded for labels of every size. */
	public var size(get, set):Float;

	/** Gets or sets the text's color, `0xAARRGGBB`. White by default. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the width that text is wrapped at, in design pixels. 0 by default. At 0, text isn't wrapped. */
	public var wrapWidth(get, set):Float;

	/** Gets or sets where each line is placed across the label's width, from 0 to 1, clamped: 0 at the left, 0.5 centered, 1 at the
		right. 0 by default. */
	public var alignment(default, set):Float = 0;

	// The text, laid out when it, its font or its wrap width changes.
	final label:UiText;

	function get_text():String
		return label.text;

	function set_text(value:String):String {
		if (refused("text"))
			return label.text;
		return label.text = value;
	}

	function get_fontHandle():ResourceHandle<FontData>
		return label.fontHandle;

	function set_fontHandle(value:ResourceHandle<FontData>):ResourceHandle<FontData> {
		if (refused("fontHandle"))
			return label.fontHandle;
		return label.fontHandle = value;
	}

	function get_size():Float
		return label.size;

	function set_size(value:Float):Float
		return label.size = value > 0 ? value : 0;

	function get_wrapWidth():Float
		return label.wrapWidth;

	function set_wrapWidth(value:Float):Float
		return label.wrapWidth = value > 0 ? value : 0;

	function set_alignment(value:Float):Float
		return alignment = value > 0 ? (value < 1 ? value : 1) : 0;

	// The label's size from its text, laid out again when it changed.
	override function prepare():Void {
		if (!label.prepare())
			return;
		width = label.width();
		height = label.height();
	}

	override function draw(renderer:Renderer, opacity:Float):Void
		label.draw(renderer, laidLeft, laidTop, laidWidth, alignment, color, opacity);

	// The font's use ended with the node.
	override function disposeTree():Void {
		super.disposeTree();
		label.dispose();
	}
}
