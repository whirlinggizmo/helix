package helix.services.fonts;

/** Specifies what a font's glyphs contain (`FontData.kind`). `Fonts.load` and `rasterize` create Coverage, `loadBitmap` and
	`rasterizeBitmap` Bitmap, and `loadDistanceField` and `rasterizeDistanceField` Distance. `loadBmFont` creates Coverage, or Distance
	for a BMFont with an sdf distance field. `packFont` and a `FontData` an application creates contain what they are provided. */
#if !macro
@:build(helix.platform.macros.EnumNames.build())
#end
enum abstract FontKind(Int) {
	/** Antialiased coverage: each texel how much of it the glyph covers. */
	var Coverage = 0;

	/** Coverage produced hard-edged: each texel covered or not, for pixel fonts drawn at their own size. */
	var Bitmap = 1;

	/** Signed distances to the outline, sharp at any size through a distance-field shader: 128 on the outline, 64 a texel, a range
		of 4 texels. A rasterized glyph has 4 texels of padding around it. A BMFont's glyph has the padding its tool wrote. */
	var Distance = 2;
}
