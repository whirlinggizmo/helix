package helix.gyre.renderer;

import helix.services.fonts.FontData;

/** Text laid out in lines in a font at a scale: broken at line breaks and, with a width, wrapped between words. A label retains one and
	lays it out again only when its text, its font or its wrap width changes. Lines wrap where a space is, the spaces at the end of a line
	not counted in its width, and a word wider than the width is broken between its characters. Cribbed from helix-render's
	`TextLayout`. */
@:noCompletion
@:allow(helix.gyre)
class TextLayout {
	// The lines as laid out, each its characters, and each one's width.
	final lines:Array<Array<Int>> = [];
	final widths:Array<Float> = [];
	// The widest line's width, in design pixels.
	var widest = 0.;
	// The font and the scale the text was laid out in.
	var font:Null<FontData> = null;
	var scale = 1.;

	function new() {}

	// Lays the text out in a font at a scale: broken at line breaks, wrapped between words past maxWidth when it is above 0, a word
	// wider than maxWidth broken between its characters, a line's spaces at its end not counted.
	function layOut(font:FontData, scale:Float, text:String, maxWidth:Float):Void {
		this.font = font;
		this.scale = scale;
		lines.resize(0);
		widths.resize(0);
		for (paragraph in (text == null ? "" : text).split("\n")) {
			var codes = Text.codes(paragraph);
			if (maxWidth <= 0) {
				add(codes);
				continue;
			}
			var line:Array<Int> = [];
			var i = 0;
			while (i < codes.length) {
				// The next word, with the spaces before it.
				var start = i;
				while (i < codes.length && codes[i] == 32)
					i++;
				while (i < codes.length && codes[i] != 32)
					i++;
				var word = codes.slice(start, i);
				var joined = line.concat(word);
				if (line.length == 0 || measure(joined) <= maxWidth) {
					line = joined;
				} else {
					add(line);
					while (word.length > 0 && word[0] == 32)
						word.shift();
					line = word;
				}
				// A word wider than the width, broken between its characters.
				while (measure(line) > maxWidth && line.length > 1) {
					var cut = line.length - 1;
					while (cut > 1 && measure(line.slice(0, cut)) > maxWidth)
						cut--;
					add(line.slice(0, cut));
					line = line.slice(cut);
				}
			}
			add(line);
		}
		widest = 0;
		for (w in widths)
			widest = Math.max(widest, w);
	}

	// The height of the lines, from the first's top to the last's bottom.
	function height():Float
		return font == null ? 0 : Text.heightOf(font, lines.length, scale);

	// The width of characters on a line, its spaces at the end left out.
	function measure(line:Array<Int>):Float {
		var end = line.length;
		while (end > 0 && line[end - 1] == 32)
			end--;
		return Text.widthOf(font, line, 0, end, scale);
	}

	function add(line:Array<Int>):Void {
		lines.push(line);
		widths.push(measure(line));
	}
}
