package helix.services.tools;

/** Represents how `FontBaker.bake` bakes a font: the files' name, the characters, and whether the glyphs are signed distances. */
typedef FontBakeOptions = {
	/** The files' name and the `.fnt`'s face. Optional; defaults to the font file's name without its extension. */
	final ?name:String;

	/** The characters baked, ranges of codepoints apart by commas, each `first-last` or one codepoint. Optional; defaults to printable
		ASCII and Latin-1, "32-126,160-255", as Gyre's `Resources.loadFontData` rasterizes. A character the font lacks is omitted. */
	final ?codepoints:String;

	/** Whether the glyphs are signed distances to their outlines (`FontKind.Distance`) in place of coverage. Optional; false by default.
		The files are then named `<name>-<size>-distance`, and the `.fnt` ends with msdf-bmfont-xml's line
		`distanceField fieldType=sdf distanceRange=4`, after the glyphs and kerning pairs, where raylib's LoadBMFont ignores it. */
	final ?distanceField:Bool;
}
