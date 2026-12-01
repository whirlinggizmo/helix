package helix.raylib;

/** Represents raylib's `Font`: its glyphs, their places on its texture, and the texture. */
class Font {
	/** Gets or sets the size the font was generated at, its glyphs' height in pixels. */
	public var baseSize:Int = 0;

	/** Gets or sets how many glyphs it has. */
	public var glyphCount:Int = 0;

	/** Gets or sets the padding around each glyph on its texture, in pixels. */
	public var glyphPadding:Int = 0;

	/** Gets or sets the texture containing the glyphs. */
	public var texture:Texture2D;

	/** Gets or sets each glyph's rectangle on the texture. */
	public var recs:Array<Rectangle> = [];

	/** Gets or sets each glyph's character, offsets, advance and image. */
	public var glyphs:Array<GlyphInfo> = [];

	// The image its texture was created from, and the texture's id, so ExportFontAsCode reads the texture's pixels as raylib reads them
	// back from the GPU, in the texture's format; null for a font created otherwise.
	@:allow(helix.raylib)
	var atlas:Null<Image> = null;

	@:allow(helix.raylib)
	var atlasTexture = 0;

	// The font opened from its TrueType or OpenType bytes, its glyphs generated at the size a screen fit draws them (ScreenText); -1 for
	// a font created otherwise. Whether the font opened it, so unloading the font closes it, where a file ensured retains its own open.
	@:allow(helix.raylib)
	var opened = -1;

	@:allow(helix.raylib)
	var ownsOpened = false;

	/** Creates a font, its fields zero or empty. See `LoadFontExAsync` and the other loads for loading a font, and
		`Raylib.GetFontDefault` for obtaining raylib's default font. */
	public function new() {}
}
