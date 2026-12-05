package helix.raylib.modules;

#if !macro
import helix.math.MathTools;
import helix.raylib.*;
import helix.raylib.Raylib.*;
import helix.math.Matrix4;
import helix.raylib.internal.Answers;
import helix.raylib.internal.DefaultFont;
import helix.raylib.internal.Models;
import helix.raylib.internal.Runtime;
import helix.raylib.internal.SyncLoads;
import helix.raylib.internal.Textures;
import helix.raylib.modules.RCore.*;
import helix.raylib.modules.RShapes.*;
import helix.raylib.modules.RTextures.*;
import helix.raylib.modules.RText.*;
import helix.raylib.modules.RModels.*;
import helix.raylib.modules.RAudio.*;
import helix.raylib.modules.RMath.*;
import helix.services.fonts.FontData;
#end

/** Provides raylib's rtext functions (fonts, drawing text, text strings), each forwarded from `Raylib` by `tools/gen_raylib.py`. */
@:noCompletion
@:allow(helix.raylib)
class RText {
	#if !macro
	// ---- Text ----

	/** Draws text in raylib's default font. See `DrawTextEx` for drawing text in another font.

		A size under 10 draws at 10.

		The letters are a tenth of the size apart.

		@param text  The text; "\n" starts a line.
		@param posX  The left edge.
		@param posY  The top edge.
		@param fontSize  The height of a line, in pixels.
		@param color  The color. */
	static function DrawText(text:String, posX:Int, posY:Int, fontSize:Int, color:Color):Void {
		if (fontSize < DefaultFont.HEIGHT)
			fontSize = DefaultFont.HEIGHT;
		DrawTextEx(GetFontDefault(), text, new Vector2(posX, posY), fontSize, Std.int(fontSize / DefaultFont.HEIGHT), color);
	}

	/** Returns the width of text's widest line as `DrawText` draws it. See `MeasureTextEx` for measuring text's height too.

		A size under 10 is measured at 10.

		@param text  The text.
		@param fontSize  The height of a line, in pixels.
		@return  The width, in pixels. */
	static function MeasureText(text:String, fontSize:Int):Int {
		if (fontSize < DefaultFont.HEIGHT)
			fontSize = DefaultFont.HEIGHT;
		return Std.int(MeasureTextEx(GetFontDefault(), text, fontSize, Std.int(fontSize / DefaultFont.HEIGHT)).x);
	}

	/** Draws text in a font. See `DrawTextPro` for drawing text turned about a point.

		Each "\n" moves down by the size and the space `SetTextLineSpacing` sets.

		@param font  The font; one without a texture draws as the default font. Null is refused, with the reason logged.
		@param text  The text; "\n" starts a line.
		@param position  The top-left corner.
		@param fontSize  The height of a line, in pixels; the font is scaled from its size to it.
		@param spacing  The space between letters, in pixels.
		@param tint  The color. */
	static function DrawTextEx(font:Font, text:String, position:Vector2, fontSize:Float, spacing:Float, tint:Color):Void {
		if (font == null) {
			refuseNull("DrawTextEx");
			return;
		}
		if (font.texture == null || font.texture.id == 0)
			font = GetFontDefault();
		var x = 0., y = 0., scale = fontSize / font.baseSize;
		for (codepoint in new haxe.iterators.StringIteratorUnicode(text)) {
			var index = GetGlyphIndex(font, codepoint);
			if (codepoint == "\n".code) {
				y += fontSize + textLineSpacing;
				x = 0;
				continue;
			}
			if (codepoint != " ".code && codepoint != "\t".code)
				DrawTextCodepoint(font, codepoint, new Vector2(position.x + x, position.y + y), fontSize, tint);
			var advance = font.glyphs[index].advanceX;
			x += (advance == 0 ? font.recs[index].width : advance) * scale + spacing;
		}
	}

	/** Draws text in a font, turned about a point.

		@param font  The font. Null is refused, with the reason logged.
		@param text  The text.
		@param position  Where the point is placed.
		@param origin  The point turned about, from the text's top-left corner.
		@param rotation  The turn, in degrees, clockwise on the screen.
		@param fontSize  The height of a line, in pixels.
		@param spacing  The space between letters, in pixels.
		@param tint  The color. */
	static function DrawTextPro(font:Font, text:String, position:Vector2, origin:Vector2, rotation:Float, fontSize:Float, spacing:Float, tint:Color):Void {
		if (font == null) {
			refuseNull("DrawTextPro");
			return;
		}
		var frame = Runtime.frame, view = frame.view;
		var m = Matrix4.fromTranslation(-origin.x, -origin.y, 0);
		m = Matrix4.compose(m, Matrix4.fromRotation(0, 0, 1, rotation * DEG2RAD));
		m = Matrix4.compose(m, Matrix4.fromTranslation(position.x, position.y, 0));
		frame.cut();
		frame.view = Matrix4.compose(m, view);
		DrawTextEx(font, text, new Vector2(), fontSize, spacing, tint);
		frame.cut();
		frame.view = view;
	}

	/** Draws one character in a font. See `DrawTextCodepoints` for drawing several.

		@param font  The font. Null is refused, with the reason logged.
		@param codepoint  The character.
		@param position  The top-left corner of its line.
		@param fontSize  The height of a line, in pixels.
		@param tint  The color. */
	static function DrawTextCodepoint(font:Font, codepoint:Int, position:Vector2, fontSize:Float, tint:Color):Void {
		if (font == null) {
			refuseNull("DrawTextCodepoint");
			return;
		}
		// Created at the size it lands on the screen, under a fit drawn at the window's resolution (ScreenText).
		if (screenGlyph != null && screenGlyph(font, codepoint, position, fontSize, tint))
			return;
		var index = GetGlyphIndex(font, codepoint);
		var scale = fontSize / font.baseSize,
			padding = font.glyphPadding,
			glyph = font.glyphs[index],
			rec = font.recs[index];
		var dest = new Rectangle(position.x + glyph.offsetX * scale - padding * scale, position.y + glyph.offsetY * scale - padding * scale,
			(rec.width + 2 * padding) * scale, (rec.height + 2 * padding) * scale);
		var source = new Rectangle(rec.x - padding, rec.y - padding, rec.width + 2 * padding, rec.height + 2 * padding);
		DrawTexturePro(font.texture, source, dest, new Vector2(), 0, tint);
	}

	/** Draws characters in a font, as `DrawTextEx` draws text.

		@param font  The font. Null is refused, with the reason logged.
		@param codepoints  The characters.
		@param codepointCount  How many of them.
		@param position  The top-left corner.
		@param fontSize  The height of a line, in pixels.
		@param spacing  The space between letters, in pixels.
		@param tint  The color. */
	static function DrawTextCodepoints(font:Font, codepoints:Array<Int>, codepointCount:Int, position:Vector2, fontSize:Float, spacing:Float, tint:Color):Void {
		if (font == null) {
			refuseNull("DrawTextCodepoints");
			return;
		}
		var x = 0., y = 0., scale = fontSize / font.baseSize;
		for (i in 0...codepointCount) {
			var codepoint = codepoints[i],
				index = GetGlyphIndex(font, codepoint);
			if (codepoint == "\n".code) {
				y += fontSize + textLineSpacing;
				x = 0;
				continue;
			}
			if (codepoint != " ".code && codepoint != "\t".code)
				DrawTextCodepoint(font, codepoint, new Vector2(position.x + x, position.y + y), fontSize, tint);
			var advance = font.glyphs[index].advanceX;
			x += (advance == 0 ? font.recs[index].width : advance) * scale + spacing;
		}
	}

	// Logs a text call with a null font, as a font is until its ...Async load's loaded callback is called: the first time only, as text
	// is drawn each frame.
	static function refuseNull(call:String):Void {
		if (nullRefused)
			return;
		nullRefused = true;
		Runtime.log(LOG_WARNING, 'FONT: $call refused: the font is null. An asynchronously loaded font is invalid until its loaded callback is called.');
	}

	static var nullRefused = false;

	/** Sets the space between lines of text, added to the size at each "\n".

		Defaults to 2 pixels.

		@param spacing  The space, in pixels. */
	static function SetTextLineSpacing(spacing:Int):Void {
		textLineSpacing = spacing;
	}

	/** Returns the size text is drawn at by `DrawTextEx`: its widest line's width, and its lines' height.

		@param font  The font. Null is refused, with the reason logged.
		@param text  The text.
		@param fontSize  The height of a line, in pixels.
		@param spacing  The space between letters, in pixels.
		@param out  Optional. The vector to populate; a new one when omitted.
		@return  The size, in pixels; 0 by 0 for null or empty text, a font without a texture or a null font. */
	static function MeasureTextEx(font:Font, text:String, fontSize:Float, spacing:Float, ?out:Vector2):Vector2 {
		if (font == null) {
			refuseNull("MeasureTextEx");
			return out == null ? new Vector2() : out.set(0, 0);
		}
		if (font.texture == null || font.texture.id == 0 || text == null || text.length == 0)
			return out == null ? new Vector2() : out.set(0, 0);
		// raylib's float arithmetic, each step rounded to single precision.
		inline function f32(x:Float):Float
			return helix.raylib.internal.Pixels.f32(x);
		fontSize = f32(fontSize);
		var width = 0., widest = 0., height = fontSize, count = 0, most = 0, scale = f32(fontSize / font.baseSize);
		for (codepoint in new haxe.iterators.StringIteratorUnicode(text)) {
			count++;
			var index = GetGlyphIndex(font, codepoint);
			if (codepoint != "\n".code) {
				var glyph = font.glyphs[index];
				width = f32(width + (glyph.advanceX > 0 ? glyph.advanceX : f32(f32(font.recs[index].width) + glyph.offsetX)));
			} else {
				if (widest < width)
					widest = width;
				count = 0;
				width = 0;
				height = f32(height + f32(fontSize + textLineSpacing));
			}
			if (most < count)
				most = count;
		}
		if (widest < width)
			widest = width;
		var x = f32(f32(widest * scale) + f32((most - 1) * f32(spacing)));
		return out == null ? new Vector2(x, height) : out.set(x, height);
	}

	/** Returns the index of a character's glyph in a font.

		A character the font lacks produces the index of the font's "?", or 0 when the font lacks that too.

		@param font  The font.
		@param codepoint  The character.
		@return  The index; 0 for a font that isn't valid (`IsFontValid`). */
	static function GetGlyphIndex(font:Font, codepoint:Int):Int {
		if (!IsFontValid(font))
			return 0;
		var fallback = 0;
		for (i in 0...font.glyphCount) {
			if (font.glyphs[i].value == "?".code)
				fallback = i;
			if (font.glyphs[i].value == codepoint)
				return i;
		}
		return fallback;
	}

	/** Returns a character's glyph in a font, as `GetGlyphIndex` locates it.

		@param font  The font.
		@param codepoint  The character.
		@return  The glyph; an empty one, every field 0, for a font that isn't valid (`IsFontValid`). */
	static function GetGlyphInfo(font:Font, codepoint:Int):GlyphInfo {
		return IsFontValid(font) ? font.glyphs[GetGlyphIndex(font, codepoint)] : new GlyphInfo();
	}

	/** Returns where a character's glyph is on its font's texture, as `GetGlyphIndex` locates it.

		@param font  The font.
		@param codepoint  The character.
		@param out  Optional. The rectangle to populate; a new one when omitted.
		@return  The rectangle, in texels; 0 by 0 at 0, 0 for a font that isn't valid (`IsFontValid`). */
	static function GetGlyphAtlasRec(font:Font, codepoint:Int, ?out:Rectangle):Rectangle {
		// A copy, so the font's own rectangle remains unchanged when a later call populates the result.
		if (IsFontValid(font))
			return font.recs[GetGlyphIndex(font, codepoint)].copy(out);
		if (out == null)
			return new Rectangle();
		out.x = out.y = out.width = out.height = 0;
		return out;
	}

	/** Returns raylib's default font, created at the first call.

		Contains 224 glyphs, Latin-1 from the space, 10 pixels high, laid out as raylib lays them out.

		Each glyph's image is its part of the font's image, white in `PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA`, so `ImageText` draws with the
		font.

		The font's texture is uploaded to the GPU when first drawn.

		@return  The font. */
	static function GetFontDefault():Font {
		if (fontDefault != null)
			return fontDefault;
		var size = 128, pixels = haxe.io.Bytes.alloc(size * size * 2);
		// White, opaque where a glyph's bit is set, clear elsewhere.
		for (i in 0...size * size >> 5) {
			var word = DefaultFont.BITS[i];
			for (j in 0...32)
				pixels.setUInt16((i * 32 + j) * 2, (word >>> j) & 1 == 1 ? 0xffff : 0x00ff);
		}
		var image = new Image(pixels, size, size, 1, PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA);
		var font = new Font();
		font.glyphCount = DefaultFont.WIDTHS.length;
		font.glyphPadding = 0;
		font.texture = LoadTextureFromImage(image);
		keepAtlas(font, image);
		Textures.keepPixels(font.texture.id);
		// raylib's layout: rows of glyphs a pixel apart, a row ending where the next glyph would reach the texture's edge.
		var line = 0, x = 1, test = 1;
		for (i in 0...font.glyphCount) {
			var w = DefaultFont.WIDTHS[i];
			var rec = new Rectangle(x, 1 + line * (DefaultFont.HEIGHT + 1), w, DefaultFont.HEIGHT);
			test += w + 1;
			if (test >= font.texture.width) {
				line++;
				x = 2 + w;
				test = x;
				rec.x = 1;
				rec.y = 1 + line * (DefaultFont.HEIGHT + 1);
			} else
				x = test;
			font.recs.push(rec);
			var glyph = new GlyphInfo();
			glyph.value = 32 + i;
			glyph.image = ImageFromImage(image, rec);
			font.glyphs.push(glyph);
		}
		font.baseSize = DefaultFont.HEIGHT;
		return fontDefault = font;
	}

	/** Returns whether a font has a size, glyphs, and their places on its texture.

		@param font  The font.
		@return  True when it has them; false for null. */
	static function IsFontValid(font:Font):Bool {
		return font != null && font.baseSize > 0 && font.glyphCount > 0 && font.recs != null && font.glyphs != null;
	}

	/** Frees a font's texture and its glyphs' images.

		Skipped for the default font.

		@param font  The font. */
	static function UnloadFont(font:Font):Void {
		if (font == fontDefault || font.texture == GetFontDefault().texture)
			return;
		if (font.ownsOpened)
			Runtime.fonts().closeFont(font.opened);
		font.opened = -1;
		font.ownsOpened = false;
		UnloadFontData(font.glyphs, font.glyphCount);
		UnloadTexture(font.texture);
	}

	/** Writes a font as a C header, and returns once it is written.

		@param font  The font.
		@param fileName  The file.
		@return  Whether it was written. Why it wasn't is logged. */
	@:waits
	static function ExportFontAsCode(font:Font, fileName:String, answer:Bool->Void):Void {
		RTextAsync.ExportFontAsCodeAsync(font, fileName, answer.bind(true), Answers.failing("ExportFontAsCode", answer, false));
	}

	// ExportFontAsCodeAsync's text, the text raylib 5.5's writes.
	static function fontAsCode(font:Font, fileName:String):String {
		var name = TextToPascal(GetFileNameWithoutExt(fileName));
		var upperName = TextToUpper(name);
		var text = new StringBuf();
		text.add("////////////////////////////////////////////////////////////////////////////////////////\n");
		text.add("//                                                                                    //\n");
		text.add("// FontAsCode exporter v1.0 - Font data exported as an array of bytes                 //\n");
		text.add("//                                                                                    //\n");
		text.add("// more info and bugs-report:  github.com/raysan5/raylib                              //\n");
		text.add("// feedback and support:       ray[at]raylib.com                                      //\n");
		text.add("//                                                                                    //\n");
		text.add("// Copyright (c) 2018-2024 Ramon Santamaria (@raysan5)                                //\n");
		text.add("//                                                                                    //\n");
		text.add("// ---------------------------------------------------------------------------------- //\n");
		text.add("//                                                                                    //\n");
		text.add("// TODO: Fill the information and license of the exported font here:                  //\n");
		text.add("//                                                                                    //\n");
		text.add("// Font name:    ....                                                                 //\n");
		text.add("// Font creator: ....                                                                 //\n");
		text.add("// Font LICENSE: ....                                                                 //\n");
		text.add("//                                                                                    //\n");
		text.add("////////////////////////////////////////////////////////////////////////////////////////\n\n");
		var image = helix.raylib.internal.FontAtlases.atlasOf(font);
		if (image.format != PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA)
			Runtime.log(LOG_WARNING, "Font export as code: Font image format is not GRAY+ALPHA!");
		var imageDataSize = GetPixelDataSize(image.width, image.height, image.format);
		var data = image.data == null ? haxe.io.Bytes.alloc(0) : image.data;
		var compDataSize = [0];
		var compData = CompressData(data, imageDataSize < data.length ? imageDataSize : data.length, compDataSize);
		inline function hex(b:Int):String
			return StringTools.hex(b, 2).toLowerCase();
		text.add('#define COMPRESSED_DATA_SIZE_FONT_$upperName ${compDataSize[0]}\n\n');
		text.add("// Font image pixels data compressed (DEFLATE)\n");
		text.add("// NOTE: Original pixel data simplified to GRAYSCALE\n");
		text.add('static unsigned char fontData_$name[COMPRESSED_DATA_SIZE_FONT_$upperName] = { ');
		for (i in 0...compDataSize[0] - 1)
			text.add(i % 20 == 0 ? '0x${hex(compData.get(i))},\n    ' : '0x${hex(compData.get(i))}, ');
		text.add('0x${hex(compData.get(compDataSize[0] - 1))} };\n\n');
		text.add("// Font characters rectangles data\n");
		text.add('static Rectangle fontRecs_$name[${font.glyphCount}] = {\n');
		for (i in 0...font.glyphCount) {
			var r = font.recs[i];
			text.add('    { ${whole(r.x)}, ${whole(r.y)}, ${whole(r.width)} , ${whole(r.height)} },\n');
		}
		text.add("};\n\n");
		text.add("// Font glyphs info data\n");
		text.add("// NOTE: No glyphs.image data provided\n");
		text.add('static GlyphInfo fontGlyphs_$name[${font.glyphCount}] = {\n');
		for (i in 0...font.glyphCount) {
			var g = font.glyphs[i];
			text.add('    { ${g.value}, ${g.offsetX}, ${g.offsetY}, ${g.advanceX}, { 0 }},\n');
		}
		text.add("};\n\n");
		text.add('// Font loading function: $name\n');
		text.add('static Font LoadFont_$name(void)\n{\n');
		text.add("    Font font = { 0 };\n\n");
		text.add('    font.baseSize = ${font.baseSize};\n');
		text.add('    font.glyphCount = ${font.glyphCount};\n');
		text.add('    font.glyphPadding = ${font.glyphPadding};\n\n');
		text.add("    // Custom font loading\n");
		text.add("    // NOTE: Compressed font image data (DEFLATE), it requires DecompressData() function\n");
		text.add('    int fontDataSize_$name = 0;\n');
		text.add('    unsigned char *data = DecompressData(fontData_$name, COMPRESSED_DATA_SIZE_FONT_$upperName, &fontDataSize_$name);\n');
		text.add('    Image imFont = { data, ${image.width}, ${image.height}, 1, ${image.format} };\n\n');
		text.add("    // Load texture from image\n");
		text.add("    if (isGpuReady) font.texture = LoadTextureFromImage(imFont);\n");
		text.add("    UnloadImage(imFont);  // Uncompressed data can be unloaded from memory\n\n");
		text.add("    // Assign glyph recs and info data directly\n");
		text.add("    // WARNING: This font data must not be unloaded\n");
		text.add('    font.recs = fontRecs_$name;\n');
		text.add('    font.glyphs = fontGlyphs_$name;\n\n');
		text.add("    return font;\n");
		text.add("}\n");
		return text.toString();
	}

	// A number as C's printf writes it with %1.0f: rounded to the nearest whole, a half to the even one, -0 for a negative rounded to 0.
	static function whole(x:Float):String {
		var floor = Math.ffloor(x), rest = x - floor;
		var rounded = rest > 0.5 ? floor + 1 : rest < 0.5 ? floor : (floor % 2 == 0 ? floor : floor + 1);
		return rounded == 0 && (x < 0 || 1 / x < 0) ? "-0" : Std.string(Std.int(rounded));
	}

	// Retains the image a font's texture was created from, for ExportFontAsCode: set by FontAtlases when the application names it, so
	// an application that doesn't name it doesn't retain any font's image.
	static var keepingAtlas:Null<(font:Font, image:Image) -> Void> = null;

	static function keepAtlas(font:Font, image:Image):Void
		if (keepingAtlas != null)
			keepingAtlas(font, image);

	/** Frees glyphs' images.

		@param glyphs  The glyphs.
		@param glyphCount  How many of them. */
	static function UnloadFontData(glyphs:Array<GlyphInfo>, glyphCount:Int):Void {
		for (i in 0...glyphCount)
			if (glyphs[i].image != null)
				UnloadImage(glyphs[i].image);
	}

	/** Packs glyphs' images into one image for a font's texture, as raylib does, and returns the image.

		The image is white, the glyphs' coverage its alpha (`PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA`).

		The image's bottom-right 3 by 3 texels are opaque white.

		The image's size is estimated from the glyphs' widths, a power of two wide.

		Packing rows in order (`packMethod` 0) doubles the image's height each time the rows are exhausted, so every glyph has its place.

		The skyline packer (`packMethod` 1) skips a glyph that doesn't fit, logs a warning, and places the glyph at 2147483648 across and
		down.

		@param glyphs  The glyphs, their images 8-bit grayscale.
		@param glyphRecs  Receives each glyph's place, replacing what it contained.
		@param glyphCount  How many glyphs; 0 for 95.
		@param fontSize  The font's size, a row's height.
		@param padding  The empty texels around each glyph.
		@param packMethod  0 packs rows in order; 1 packs by height, as raylib's skyline packer.
		@return  The image. */
	static function GenImageFontAtlas(glyphs:Array<GlyphInfo>, glyphRecs:Array<Rectangle>, glyphCount:Int, fontSize:Int, padding:Int, packMethod:Int):Image {
		var atlas = new Image();
		if (glyphs == null) {
			Runtime.log(LOG_WARNING, "FONT: Provided glyphs info not valid, returning empty image atlas");
			return atlas;
		}
		glyphCount = glyphCount > 0 ? glyphCount : 95;
		var total = 0;
		for (i in 0...glyphCount)
			total += glyphs[i].image.width + 2 * padding;
		var padded = fontSize + 2 * padding;
		// raylib's estimate, in single precision as it works it out.
		inline function f32(x:Float):Float
			return helix.raylib.internal.Pixels.f32(x);
		var area = f32(total * padded * f32(1.2)),
			size = Std.int(Math.pow(2, Math.fceil(f32(f32(Math.log(f32(Math.sqrt(area)))) / f32(Math.log(2))))));
		atlas.width = size;
		atlas.height = area < Std.int(size * size / 2) ? Std.int(size / 2) : size;
		var gray = haxe.io.Bytes.alloc(atlas.width * atlas.height);
		var recs = [for (_ in 0...glyphCount) new Rectangle()];
		// A glyph's texels inside the atlas, those past its edges left out.
		inline function blit(glyph:GlyphInfo, left:Int, top:Int)
			for (y in 0...glyph.image.height)
				for (x in 0...glyph.image.width)
					if (left + x >= 0 && left + x < atlas.width && top + y >= 0 && top + y < atlas.height)
						gray.set((top + y) * atlas.width + left + x, (glyph.image.data : haxe.io.Bytes).get(y * glyph.image.width + x));
		if (packMethod == 0) {
			var x = padding, y = padding;
			for (i in 0...glyphCount) {
				var glyph = glyphs[i];
				if (x >= atlas.width - glyph.image.width - 2 * padding) {
					x = padding;
					y += fontSize + 2 * padding;
					// Out of rows: the atlas's height is doubled, retaining what it contains.
					if (y > atlas.height - fontSize - padding) {
						Runtime.log(LOG_WARNING, "FONT: Updating atlas size to fit all characters");
						var taller = haxe.io.Bytes.alloc(atlas.width * atlas.height * 2);
						taller.blit(0, gray, 0, gray.length);
						gray = taller;
						atlas.height *= 2;
					}
				}
				blit(glyph, x, y);
				recs[i] = new Rectangle(x, y, glyph.image.width, glyph.image.height);
				x += glyph.image.width + 2 * padding;
			}
		} else if (packMethod == 1) {
			var sizes = [];
			for (i in 0...glyphCount) {
				sizes.push(glyphs[i].image.width + 2 * padding);
				sizes.push(glyphs[i].image.height + 2 * padding);
			}
			var places = helix.math.RectanglePacker.pack(atlas.width, atlas.height, sizes);
			for (i in 0...glyphCount) {
				var glyph = glyphs[i],
					x = places[i * 3] + padding,
					y = places[i * 3 + 1] + padding;
				recs[i] = new Rectangle(x, y, glyph.image.width, glyph.image.height);
				if (places[i * 3 + 2] == 1)
					blit(glyph, x, y);
				else {
					// A glyph left out is placed where stb_rect_pack marks it, at its largest coordinate, as a float.
					recs[i].x = recs[i].y = f32(2147483647.0 + padding);
					Runtime.log(LOG_WARNING, 'FONT: Failed to package glyph (0x${StringTools.hex(glyph.value, 2).toLowerCase()})');
				}
			}
		}
		// raylib's white texels, for shapes drawn from the font's texture, in an atlas big enough for them.
		if (atlas.width >= 3 && atlas.height >= 3)
			for (i in 0...3)
				for (j in 0...3)
					gray.set((atlas.height - 1 - i) * atlas.width + atlas.width - 1 - j, 255);
		var pixels = haxe.io.Bytes.alloc(atlas.width * atlas.height * 2);
		for (i in 0...atlas.width * atlas.height) {
			pixels.set(i * 2, 255);
			pixels.set(i * 2 + 1, gray.get(i));
		}
		atlas.data = pixels;
		atlas.format = PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA;
		atlas.mipmaps = 1;
		glyphRecs.resize(0);
		for (r in recs)
			glyphRecs.push(r);
		return atlas;
	}

	/** Returns a font read from an image of glyphs in rows on a key color, as raylib reads it.

		The key's border before the first glyph sets the space between glyphs and between rows.

		Each glyph is a run of pixels that aren't the key, numbered from `firstChar`.

		The key becomes clear on the font's texture.

		An image without such a border produces the default font.

		A glyph's height stops at the image's bottom and its width at the image's right edge.

		At most 256 glyphs are read.

		@param image  The image, in any uncompressed format.
		@param key  The color around the glyphs.
		@param firstChar  The first glyph's character.
		@return  The font. */
	static function LoadFontFromImage(image:Image, key:Color, firstChar:Int):Font {
		var defaults = GetFontDefault();
		var font = new Font();
		font.baseSize = defaults.baseSize;
		font.glyphCount = defaults.glyphCount;
		font.glyphPadding = defaults.glyphPadding;
		font.texture = defaults.texture;
		font.atlas = defaults.atlas;
		font.atlasTexture = defaults.atlasTexture;
		font.recs = defaults.recs;
		font.glyphs = defaults.glyphs;
		var width = image.width, height = image.height, count = width * height;
		var pixels = helix.raylib.internal.Pixels.colors(image.data, width, height, image.format);
		var k = helix.raylib.internal.Pixels.ofColor(key);
		// A pixel past the image reads as the key, where raylib's reads past its pixels.
		inline function isKey(i:Int):Bool
			return i < 0 || i >= count || pixels.getInt32(i * 4) == k;
		var x = 0, y = 0;
		while (y < height) {
			x = 0;
			while (x < width && isKey(y * width + x))
				x++;
			if (!isKey(y * width + x))
				break;
			y++;
		}
		if (x == 0 || y == 0)
			return font;
		var charSpacing = x, lineSpacing = y, charHeight = 0;
		while (lineSpacing + charHeight < height && !isKey((lineSpacing + charHeight) * width + charSpacing))
			charHeight++;
		var values:Array<Int> = [], recs:Array<Rectangle> = [];
		var lineToRead = 0, xPosToRead = charSpacing;
		while (lineSpacing + lineToRead * (charHeight + lineSpacing) < height) {
			var row = (lineSpacing + (charHeight + lineSpacing) * lineToRead) * width;
			while (xPosToRead < width && !isKey(row + xPosToRead) && values.length < 256) {
				var charWidth = 0;
				while (xPosToRead + charWidth < width && !isKey(row + xPosToRead + charWidth))
					charWidth++;
				values.push(firstChar + values.length);
				recs.push(new Rectangle(xPosToRead, lineSpacing + lineToRead * (charHeight + lineSpacing), charWidth, charHeight));
				xPosToRead += charWidth + charSpacing;
			}
			lineToRead++;
			xPosToRead = charSpacing;
		}
		for (i in 0...count)
			if (pixels.getInt32(i * 4) == k)
				pixels.setInt32(i * 4, 0);
		var fontClear = new Image(pixels, width, height, 1, PIXELFORMAT_UNCOMPRESSED_R8G8B8A8);
		font.texture = LoadTextureFromImage(fontClear);
		keepAtlas(font, fontClear);
		Textures.keepPixels(font.texture.id);
		font.glyphCount = values.length;
		font.glyphPadding = 0;
		font.recs = recs;
		font.glyphs = [];
		for (i in 0...values.length) {
			var glyph = new GlyphInfo();
			glyph.value = values[i];
			glyph.image = ImageFromImage(fontClear, recs[i]);
			font.glyphs.push(glyph);
		}
		font.baseSize = recs.length > 0 ? Std.int(recs[0].height) : 0;
		return font;
	}

	/** Loads a font from a file: TrueType or OpenType at 32 pixels with the printable ASCII characters, an AngelCode BMFont file, or an
		image of glyphs (PNG, BMP, TGA, JPEG or GIF) as raylib reads one.

		A file ensured (`EnsureAssetAsync`, `helix.raylib.extras.Assets`) loads at once, its glyphs created during the call. Natively any
		other file is read and its glyphs created during the call. In a page it can't be: the load logs why and returns raylib's default
		font, as raylib's load of a missing file does. See `LoadFontAsync` for loading it asynchronously.

		@param fileName  The file.
		@return  The font, the application's until `UnloadFont`. */
	static function LoadFont(fileName:String):Font {
		var path = keyOf(fileName);
		var opened = Runtime.openFonts.get(path),
			bmFont = Runtime.bmFonts.get(path);
		return SyncLoads.load(fileName, opened != null || bmFont != null || RTextures.imageReady(path), () -> {
			if (opened == null && bmFont == null)
				return RTextAsync.imageFont(RTextures.LoadImage(path));
			var font = opened != null ? openedFont(opened, 32, null, 95) : fromBmFont(bmFont);
			SetTextureFilter(font.texture, TEXTURE_FILTER_POINT);
			return font;
		}, (loaded, failed) -> RTextAsync.loadFont(fileName, loaded, failed),
			GetFontDefault);
	}

	/** Loads a TrueType or OpenType font at a size, with the characters requested.

		A file ensured (`EnsureAssetAsync`, `helix.raylib.extras.Assets`) loads at once, its glyphs created during the call. Natively any
		other file is read and its glyphs created during the call. In a page it can't be: the load logs why and returns raylib's default
		font, as raylib's load of a missing file does. See `LoadFontExAsync` for loading it asynchronously.

		@param fileName  The file.
		@param fontSize  The glyphs' size: the height of a line, in pixels.
		@param codepoints  The characters, or null for those from the space on.
		@param codepointCount  How many characters; 0 for 95, the printable ASCII when `codepoints` is null.
		@return  The font, the application's until `UnloadFont`. */
	static function LoadFontEx(fileName:String, fontSize:Int, codepoints:Array<Int>, codepointCount:Int):Font {
		var path = keyOf(fileName);
		var opened = Runtime.openFonts.get(path);
		return SyncLoads.load(fileName, opened != null, () -> openedFont(opened, fontSize, codepoints, codepointCount),
			(loaded, failed) -> RTextAsync.LoadFontExAsync(fileName, fontSize, codepoints, codepointCount, loaded, failed), GetFontDefault);
	}

	// A font an ensure opened, its glyphs rasterized during the call, as LoadFontFromMemoryAsync creates one.
	static function openedFont(opened:Int, fontSize:Int, codepoints:Array<Int>, codepointCount:Int):Font {
		var count = codepointCount > 0 ? codepointCount : 95;
		var wanted = codepoints == null ? [for (i in 0...count) 32 + i] : codepoints.slice(0, count);
		var raster = Runtime.fonts().rasterizeOpened(opened, fontSize, wanted);
		var font = fontOf(foundGlyphs(raster.glyphs, raster.ascent, fontSize), fontSize);
		if (font != fontDefault)
			font.opened = opened;
		return font;
	}

	/** Unsupported. See `LoadFontFromMemoryAsync` for loading a font from a file's bytes.

		@param fileType  The file's extension.
		@param fileData  The file's bytes.
		@param dataSize  How many.
		@param fontSize  The size.
		@param codepoints  The characters.
		@param codepointCount  How many of them.
		@return  Never returns. */
	@:unsupported("LoadFontFromMemory: Unsupported. Use LoadFontFromMemoryAsync(fileType:String, fileData:haxe.io.Bytes, dataSize:Int, fontSize:Int, codepoints:Array<Int>, codepointCount:Int, loaded:Font->Void, ?failed:String->Void) instead.")
	static function LoadFontFromMemory(fileType:String, fileData:haxe.io.Bytes, dataSize:Int, fontSize:Int, codepoints:Array<Int>, codepointCount:Int):Font {
		throw "LoadFontFromMemory is unimplemented";
	}

	/** Unsupported. See `LoadFontDataAsync` for rasterizing glyphs.

		@param fileData  The font file's bytes.
		@param dataSize  How many.
		@param fontSize  The size.
		@param codepoints  The characters.
		@param codepointCount  How many of them.
		@param type  The glyphs' kind (`FONT_*`).
		@return  Never returns. */
	@:unsupported("LoadFontData: Unsupported. Use LoadFontDataAsync(fileData:haxe.io.Bytes, dataSize:Int, fontSize:Int, codepoints:Array<Int>, codepointCount:Int, type:Int, loaded:Array<GlyphInfo>->Void, ?failed:String->Void) instead.")
	static function LoadFontData(fileData:haxe.io.Bytes, dataSize:Int, fontSize:Int, codepoints:Array<Int>, codepointCount:Int, type:Int):Array<GlyphInfo> {
		throw "LoadFontData is unimplemented";
	}

	// raylib's LoadFontData, from the fonts service's glyphs (FONT_BITMAP's rendered hard-edged there): a glyph the font lacks is empty,
	// a space is a blank image as wide as its advance, and offsets are from the line's top.
	static function fontData(raster:Array<helix.platform.RasterGlyph>, ascent:Float, fontSize:Int, type:Int):Array<GlyphInfo> {
		return [
			for (r in raster) {
				var glyph = new GlyphInfo();
				glyph.value = r.codepoint;
				glyph.image = new Image();
				if (r.found) {
					glyph.offsetX = r.offsetX;
					glyph.offsetY = r.offsetY;
					if (r.width > 0 && r.height > 0 && !(type == FONT_SDF && r.codepoint == " ".code)) {
						glyph.advanceX = Std.int(r.advance);
						glyph.offsetY += Std.int(ascent);
						glyph.image.data = r.pixels;
						glyph.image.width = r.width;
						glyph.image.height = r.height;
						glyph.image.mipmaps = 1;
						glyph.image.format = PIXELFORMAT_UNCOMPRESSED_GRAYSCALE;
					}
					if (r.codepoint == " ".code) {
						glyph.advanceX = Std.int(r.advance);
						glyph.image.data = haxe.io.Bytes.alloc(glyph.advanceX * fontSize);
						glyph.image.width = glyph.advanceX;
						glyph.image.height = fontSize;
						glyph.image.mipmaps = 1;
						glyph.image.format = PIXELFORMAT_UNCOMPRESSED_GRAYSCALE;
					}
				}
				glyph;
			}
		];
	}

	// raylib 6.2's LoadFontData, as its LoadFontEx and LoadFontFromMemory use it: only the glyphs the font has, so a character it lacks
	// draws as its '?'; each Unicode space a blank image as wide as its advance (without an image when that isn't above 0); offsets from
	// the line's top.
	static function foundGlyphs(raster:Array<helix.platform.RasterGlyph>, ascent:Float, fontSize:Int):Array<GlyphInfo> {
		var glyphs = [];
		for (r in raster) {
			if (!r.found)
				continue;
			var glyph = new GlyphInfo();
			glyph.value = r.codepoint;
			glyph.image = new Image();
			glyph.offsetX = r.offsetX;
			glyph.offsetY = r.offsetY;
			if (r.width > 0 && r.height > 0) {
				glyph.advanceX = Std.int(r.advance);
				glyph.offsetY += Std.int(ascent);
				glyph.image.data = r.pixels;
				glyph.image.width = r.width;
				glyph.image.height = r.height;
				glyph.image.mipmaps = 1;
				glyph.image.format = PIXELFORMAT_UNCOMPRESSED_GRAYSCALE;
			}
			if (SPACES.indexOf(r.codepoint) >= 0) {
				glyph.advanceX = Std.int(r.advance);
				glyph.image = new Image();
				glyph.image.width = glyph.advanceX;
				glyph.image.height = fontSize;
				glyph.image.mipmaps = 1;
				glyph.image.format = PIXELFORMAT_UNCOMPRESSED_GRAYSCALE;
				if (glyph.advanceX > 0)
					glyph.image.data = haxe.io.Bytes.alloc(glyph.advanceX * fontSize);
				else
					glyph.advanceX = 0;
			}
			glyphs.push(glyph);
		}
		if (glyphs.length < raster.length)
			Runtime.log(LOG_WARNING, 'FONT: Requested codepoints glyphs found: [${glyphs.length}/${raster.length}]');
		return glyphs;
	}

	// The Unicode spaces raylib 6.2 assigns blank glyphs: the ASCII space, the no-break space, the Ogham space mark, U+2000 to U+200A, the
	// narrow no-break space, the medium mathematical space and the ideographic space.
	static final SPACES = [
		0x20, 0xA0, 0x1680, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x202F, 0x205F, 0x3000
	];

	// raylib's LoadFontFromMemory, from the glyphs: packed with 4 texels of padding into the texture, each glyph's image its part of it;
	// the default font when there aren't any.
	static function fontOf(glyphs:Array<GlyphInfo>, fontSize:Int):Font {
		if (glyphs.length == 0) {
			Runtime.log(LOG_WARNING, "FONT: Font is not supported by LoadFontEx/LoadFontFromMemory or no glyphs found, reverted to default font");
			return GetFontDefault();
		}
		var font = new Font();
		font.baseSize = fontSize;
		font.glyphCount = glyphs.length;
		font.glyphs = glyphs;
		font.glyphPadding = 4;
		var atlas = GenImageFontAtlas(glyphs, font.recs, font.glyphCount, font.baseSize, font.glyphPadding, 0);
		font.texture = LoadTextureFromImage(atlas);
		keepAtlas(font, atlas);
		Textures.keepPixels(font.texture.id);
		for (i in 0...font.glyphCount) {
			var rec = font.recs[i],
				image = new Image(),
				part = haxe.io.Bytes.alloc(Std.int(rec.width * rec.height) * 2);
			for (y in 0...Std.int(rec.height))
				part.blit(y * Std.int(rec.width) * 2, atlas.data, ((Std.int(rec.y) + y) * atlas.width + Std.int(rec.x)) * 2, Std.int(rec.width) * 2);
			image.data = part;
			image.width = Std.int(rec.width);
			image.height = Std.int(rec.height);
			image.mipmaps = 1;
			image.format = PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA;
			font.glyphs[i].image = image;
		}
		Runtime.log(LOG_INFO, 'FONT: Data loaded successfully (${font.baseSize} pixel size | ${font.glyphCount} glyphs)');
		return font;
	}

	// raylib's LoadBMFont, from what the fonts service read: its size the line height, without padding, each glyph's offset from the
	// line's top and its image its part of the atlas.
	static function fromBmFont(read:FontData):Font {
		var font = new Font(), atlas = read.atlas;
		font.baseSize = Std.int(read.size);
		font.glyphCount = read.glyphs.length;
		font.glyphPadding = 0;
		font.texture = new Texture2D(Textures.fromImage(atlas.path, atlas), atlas.width, atlas.height);
		Textures.keepPixels(font.texture.id);
		keepAtlas(font, new Image(atlas.pixels, atlas.width, atlas.height, 1, PIXELFORMAT_UNCOMPRESSED_R8G8B8A8));
		for (g in read.glyphs) {
			font.recs.push(new Rectangle(g.x, g.y, g.width, g.height));
			var glyph = new GlyphInfo();
			glyph.value = g.codepoint;
			glyph.offsetX = Std.int(g.offsetX);
			glyph.offsetY = Std.int(g.offsetY + read.ascent);
			glyph.advanceX = Std.int(g.advance);
			glyph.image = new Image();
			// A character placed past its page's edge, which a .fnt may claim, reads as empty there.
			var part = haxe.io.Bytes.alloc(g.width * g.height * 4),
				inside = g.x + g.width <= atlas.width ? g.width : atlas.width - g.x;
			for (row in 0...g.height)
				if (g.y + row < atlas.height && inside > 0)
					part.blit(row * g.width * 4, atlas.pixels, ((g.y + row) * atlas.width + g.x) * 4, inside * 4);
			glyph.image.data = part;
			glyph.image.width = g.width;
			glyph.image.height = g.height;
			glyph.image.mipmaps = 1;
			glyph.image.format = PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
			font.glyphs.push(glyph);
		}
		return font;
	}

	static var textLineSpacing = 2;
	static var fontDefault:Null<Font> = null;

	// Set by ScreenText, linked by SetScreenFit: draws a glyph created at the size it lands on the screen, false when it doesn't; and
	// opens a TrueType or OpenType font's bytes for it. It doesn't have an initializer, as hxcpp would execute one after ScreenText's
	// start sets them.
	static var screenGlyph:Null<(font:Font, codepoint:Int, position:Vector2, fontSize:Float, tint:Color) -> Bool>;
	static var screenFontBytes:Null<(font:Font, bytes:haxe.io.Bytes) -> Void>;

	// raylib's MAX_TEXT_BUFFER_LENGTH, the bytes of the buffer its text functions write into, its terminating 0 among them, and
	// MAX_TEXTSPLIT_COUNT, the most pieces TextSplit returns.
	static inline final BUFFER = 1024;
	static inline final SPLIT = 128;

	/** Draws the frames a second as "60 FPS", 20 pixels high in the default font.

		Green at 30 or more, orange under 30, red under 15.

		@param posX  The left edge.
		@param posY  The top edge. */
	static function DrawFPS(posX:Int, posY:Int):Void {
		var fps = GetFPS();
		var color = fps < 15 ? RED : fps < 30 ? ORANGE : LIME;
		DrawText('${fps < 10 ? " " : ""}$fps FPS', posX, posY, 20, color);
	}

	// ---- Text strings ----

	/** Returns text formatted as C's `printf` formats it.

		Accepts `%d` and `%i`, `%u`, `%f` and `%F`, `%e` and `%E`, `%g` and `%G`, `%x`, `%X`, `%o`, `%c` (a character code), `%s` and `%%`.

		Accepts C's flags (`-`, `0`, `+`, space, `#`), widths and precisions, as in `%5d`, `%-8s`, `%03i` and `%*d`.

		`%f` writes 6 places unless a precision is provided, as in `%.2f`.

		Reads and ignores C's length modifiers (`l`, `ll`, `h`, `z`).

		Text past 1023 UTF-8 bytes is cut to its first 1020, and "..." ends it.

		@param text  The format.
		@param args  The values, one for each conversion.
		@return  The text; empty for a null format. */
	static function TextFormat(text:String, args:haxe.extern.Rest<Dynamic>):String {
		if (text == null)
			return "";
		var out = new StringBuf();
		var next = 0;
		var i = 0;
		function take():Dynamic
			return next < args.length ? args[next++] : null;
		function digits():Int {
			var n = 0;
			while (i < text.length && text.charCodeAt(i) >= "0".code && text.charCodeAt(i) <= "9".code)
				n = n * 10 + text.charCodeAt(i++) - "0".code;
			return n;
		}
		while (i < text.length) {
			var c = text.charAt(i++);
			if (c != "%") {
				out.add(c);
				continue;
			}
			var flags = "";
			while (i < text.length && "-0+ #".indexOf(text.charAt(i)) >= 0)
				flags += text.charAt(i++);
			var width = 0;
			if (text.charAt(i) == "*") {
				i++;
				width = Std.int(number(take()));
				if (width < 0) {
					flags += "-";
					width = -width;
				}
			} else
				width = digits();
			var precision = -1;
			if (text.charAt(i) == ".") {
				i++;
				if (text.charAt(i) == "*") {
					i++;
					precision = Std.int(number(take()));
				} else
					precision = digits();
			}
			while (i < text.length && "hlLqjzt".indexOf(text.charAt(i)) >= 0)
				i++;
			if (i >= text.length)
				break;
			var conversion = text.charAt(i++);
			if (conversion == "%") {
				out.add("%");
				continue;
			}
			out.add(formatted(conversion, take(), flags, width, precision));
		}
		// raylib's buffer of 1024 bytes: text that doesn't fit is cut, "..." over its last three.
		var result = out.toString(), bytes = utf8(result);
		return bytes.length >= BUFFER ? decoded(bytes, 0, BUFFER - 4) + "..." : result;
	}

	// One conversion of TextFormat's, padded to its width.
	static function formatted(conversion:String, value:Dynamic, flags:String, width:Int, precision:Int):String {
		var sign = "", body = "", numeric = true;
		var v = number(value);
		switch conversion {
			case "d" | "i":
				var whole = Std.int(v);
				sign = whole < 0 ? "-" : flags.indexOf("+") >= 0 ? "+" : flags.indexOf(" ") >= 0 ? " " : "";
				body = wholeDigits(Math.abs(whole));
				while (body.length < precision)
					body = "0" + body;
			case "u":
				var whole:Float = Std.int(v);
				body = wholeDigits(whole < 0 ? whole + 4294967296.0 : whole);
			case "x" | "X" | "o":
				var whole = Std.int(v);
				if (conversion == "o") {
					body = whole == 0 ? "0" : "";
					while (whole != 0) {
						body = (whole & 7) + body;
						whole = whole >>> 3;
					}
				} else {
					body = StringTools.hex(whole);
					if (whole < 0)
						body = body.substr(body.length - 8);
					if (conversion == "x")
						body = body.toLowerCase();
				}
				while (body.length < precision)
					body = "0" + body;
				if (flags.indexOf("#") >= 0 && Std.int(v) != 0)
					body = (conversion == "o" ? "0" : conversion == "x" ? "0x" : "0X") + body;
			case "f" | "F" | "e" | "E" | "g" | "G":
				sign = v < 0 || 1 / v < 0 ? "-" : flags.indexOf("+") >= 0 ? "+" : flags.indexOf(" ") >= 0 ? " " : "";
				var size = Math.abs(v);
				var upper = conversion == conversion.toUpperCase();
				var places = precision < 0 ? 6 : precision;
				if (Math.isNaN(size))
					body = upper ? "NAN" : "nan";
				else if (!Math.isFinite(size))
					body = upper ? "INF" : "inf";
				else if (conversion == "f" || conversion == "F")
					body = fixed(size, places);
				else if (conversion == "e" || conversion == "E")
					body = exponent(size, places, upper);
				else {
					var p = precision < 0 ? 6 : precision == 0 ? 1 : precision;
					var e = size == 0 ? 0 : Std.parseInt(exponent(size, p - 1, false).split("e")[1]);
					body = p > e && e >= -4 ? fixed(size, p - 1 - e) : exponent(size, p - 1, upper);
					if (flags.indexOf("#") < 0)
						body = trimmed(body);
				}
				if (!Math.isFinite(size))
					numeric = false;
			case "c":
				numeric = false;
				body = String.fromCharCode(Std.int(v));
			case _:
				numeric = false;
				body = value == null ? "(null)" : Std.string(value);
				if (precision >= 0 && conversion == "s")
					body = body.substr(0, precision);
		}
		var length = sign.length + body.length;
		if (width <= length)
			return sign + body;
		var fill = StringTools.rpad("", " ", width - length);
		if (flags.indexOf("-") >= 0)
			return sign + body + fill;
		var zeros = numeric && flags.indexOf("0") >= 0 && !(precision >= 0 && "dixXou".indexOf(conversion) >= 0);
		return zeros ? sign + StringTools.rpad("", "0", width - length) + body : fill + sign + body;
	}

	// A value of TextFormat's as a number: an Int's or a Float's own, a Bool's 1 or 0, text's as parsed.
	static function number(value:Dynamic):Float {
		if (value == null)
			return 0;
		if (Std.isOfType(value, Int))
			return (value : Int);
		if (Std.isOfType(value, Float))
			return (value : Float);
		if (Std.isOfType(value, Bool))
			return value ? 1 : 0;
		return Std.parseFloat(Std.string(value));
	}

	// A whole number stored in a Float, in decimal digits, however large.
	static function wholeDigits(x:Float):String {
		if (x < 2147483648.0)
			return Std.string(Std.int(x));
		var out = "";
		while (x >= 1) {
			out = Std.int(x % 10) + out;
			x = Math.ffloor(x / 10);
		}
		return out;
	}

	// A number not below 0 with a number of decimal places, rounded as C rounds it.
	static function fixed(x:Float, places:Int):String {
		var scale = Math.pow(10, places);
		var rounded = scaled(x, scale);
		var whole = Math.ffloor(rounded / scale);
		if (places == 0)
			return wholeDigits(whole);
		var fraction = wholeDigits(rounded - whole * scale);
		while (fraction.length < places)
			fraction = "0" + fraction;
		return wholeDigits(whole) + "." + fraction;
	}

	// x times scale, a power of 10, rounded to a whole number as C's printf rounds: to the nearest, a tie to even, judged on the exact
	// product. A product that rounds to a half is a tie only when the multiplication was exact; its error, determined as Dekker's
	// product determines it, indicates which way it leans.
	static function scaled(x:Float, scale:Float):Float {
		var product = x * scale;
		var whole = Math.ffloor(product);
		var fraction = product - whole;
		if (fraction != 0.5)
			return fraction < 0.5 ? whole : whole + 1;
		var error = productError(x, scale, product);
		return error < 0 ? whole : error > 0 ? whole + 1 : whole % 2 == 0 ? whole : whole + 1;
	}

	// a * b - product, exactly, for product the rounded a * b.
	static function productError(a:Float, b:Float, product:Float):Float {
		var ca = 134217729.0 * a, cb = 134217729.0 * b;
		var aHigh = ca - (ca - a), bHigh = cb - (cb - b);
		var aLow = a - aHigh, bLow = b - bHigh;
		return ((aHigh * bHigh - product) + aHigh * bLow + aLow * bHigh) + aLow * bLow;
	}

	// A number not below 0 as C's %e has it: one digit, the places after it, and the exponent of 10, at least two digits.
	static function exponent(x:Float, places:Int, upper:Bool):String {
		var e = x == 0 ? 0 : Math.floor(Math.log(x) / Math.log(10));
		var mantissa = x == 0 ? "0" : fixed(x / Math.pow(10, e), places);
		// The logarithm can miss by one, and rounding can reach 10.
		if (x != 0 && Std.parseFloat(mantissa) >= 10) {
			e++;
			mantissa = fixed(x / Math.pow(10, e), places);
		} else if (x != 0 && Std.parseFloat(mantissa) < 1) {
			e--;
			mantissa = fixed(x / Math.pow(10, e), places);
		}
		if (x == 0 && places > 0)
			mantissa = fixed(0, places);
		var power = Std.string(MathTools.abs(e));
		return mantissa + (upper ? "E" : "e") + (e < 0 ? "-" : "+") + (power.length < 2 ? "0" + power : power);
	}

	// %g's text without the zeros ending its fraction or a point left alone.
	static function trimmed(text:String):String {
		var parts = text.split(text.indexOf("E") >= 0 ? "E" : "e");
		var number = parts[0];
		if (number.indexOf(".") >= 0) {
			while (StringTools.endsWith(number, "0"))
				number = number.substr(0, number.length - 1);
			if (StringTools.endsWith(number, "."))
				number = number.substr(0, number.length - 1);
		}
		return parts.length > 1 ? number + (text.indexOf("E") >= 0 ? "E" : "e") + parts[1] : number;
	}

	/** Unsupported. Assigning `dst = src` copies the text.

		@param dst  The text written into.
		@param src  The text copied.
		@return  Never returns. */
	@:unsupported("TextCopy: Unsupported. Assign it instead: dst = src")
	static function TextCopy(dst:String, src:String):Int {
		throw "TextCopy is unimplemented";
	}

	/** Unsupported. Joining `text += append` appends the text.

		@param text  The text written into.
		@param append  The text appended.
		@param position  The cursor, in bytes.
		@return  Never returns. */
	@:unsupported("TextAppend: Unsupported. Join the text instead: text += append")
	static function TextAppend(text:String, append:String, position:Array<Int>):Void {
		throw "TextAppend is unimplemented";
	}

	/** Returns whether two texts are the same.

		@param text1  The first text.
		@param text2  The second text.
		@return  True when they are; false when either is null. */
	static function TextIsEqual(text1:String, text2:String):Bool {
		return text1 != null && text2 != null && text1 == text2;
	}

	/** Returns the length of text in UTF-8 bytes, as raylib counts it: "héllo" is 6.

		The text functions' positions and lengths are all in these bytes.

		`String.length` counts otherwise, and not alike on every target.

		@param text  The text.
		@return  The length, in bytes; 0 for null text. */
	static function TextLength(text:String):Int {
		if (text == null)
			return 0;
		var length = 0;
		for (codepoint in new haxe.iterators.StringIteratorUnicode(text))
			length += codepoint < 0x80 ? 1 : codepoint < 0x800 ? 2 : codepoint < 0x10000 ? 3 : 4;
		return length;
	}

	/** Returns a piece of text, by its place in UTF-8 bytes.

		The piece stops at the text's end and is at most 1023 bytes.

		A character the piece cuts through becomes a "?" for each of its bytes in the piece.

		@param text  The text.
		@param position  Where the piece starts, in bytes from the start.
		@param length  How long it is, in bytes.
		@return  The piece; empty for null text, a position below 0 or at or past the end, or a length below 1. */
	static function TextSubtext(text:String, position:Int, length:Int):String {
		if (text == null || position < 0 || length <= 0)
			return "";
		var bytes = utf8(text), total = bytes.length;
		if (position >= total)
			return "";
		if (length > total - position)
			length = total - position;
		if (length >= BUFFER)
			length = BUFFER - 1;
		return decoded(bytes, position, position + length);
	}

	/** Returns text with every piece of it that matches replaced, from the start, each match after the one before.

		@param text  The text.
		@param replace  The text replaced.
		@param by  The text inserted in its place.
		@return  The new text; null when any is null or `replace` is empty. */
	static function TextReplace(text:String, replace:String, by:String):String {
		if (text == null || replace == null || by == null || replace.length == 0)
			return null;
		return text.split(replace).join(by);
	}

	/** Returns text with other text inserted at a place in UTF-8 bytes.

		The result is at most 1022 bytes.

		A character the place cuts through becomes a "?" for each of its bytes.

		@param text  The text.
		@param insert  The text inserted.
		@param position  Where, in bytes from the start, clamped to the end.
		@return  The new text; empty when either is null, the position is below 0, or the result is too long. */
	static function TextInsert(text:String, insert:String, position:Int):String {
		var inserted = insertedAt(text, insert, position);
		return inserted == null || inserted.length >= BUFFER - 1 ? "" : decoded(inserted, 0, inserted.length);
	}

	// raylib's TextInsert's bytes, before its limit: null when it doesn't return anything.
	static function insertedAt(text:String, insert:String, position:Int):Null<Array<Int>> {
		if (text == null || insert == null || position < 0)
			return null;
		var bytes = utf8(text);
		if (position > bytes.length)
			position = bytes.length;
		return bytes.slice(0, position).concat(utf8(insert)).concat(bytes.slice(position));
	}

	/** Returns texts joined into one, a delimiter between each two.

		The result is at most 1023 UTF-8 bytes.

		A text that would increase the result past 1023 bytes, with its delimiter, is skipped, and the texts after it are still joined.

		@param textList  The texts; a null one is empty.
		@param count  How many of them.
		@param delimiter  The text between them; null when there isn't one.
		@return  The joined text. */
	static function TextJoin(textList:Array<String>, count:Int, delimiter:String):String {
		var out = [], between = utf8(delimiter);
		for (i in 0...count) {
			var piece = utf8(textList[i]);
			if (out.length + piece.length + between.length < BUFFER) {
				out = out.concat(piece);
				if (between.length > 0 && i < count - 1)
					out = out.concat(between);
			}
		}
		return decoded(out, 0, out.length);
	}

	/** Returns the pieces of text between a delimiter: one more than the delimiters the text contains, an empty one between two
		together.

		The delimiter is one byte, its low 8 bits.

		Only the text's first 1023 UTF-8 bytes are read.

		There are at most 128 pieces, the last of them empty when the text contains more.

		A character a piece cuts through becomes a "?" for each of its bytes.

		@param text  The text.
		@param delimiter  The byte between pieces, such as `",".code`.
		@param count  Receives how many pieces there are, at its index 0; 0 for null text.
		@return  The pieces; empty for null text. */
	static function TextSplit(text:String, delimiter:Int, count:Array<Int>):Array<String> {
		var pieces = [];
		if (text != null) {
			var bytes = utf8(text), byte = delimiter & 0xFF, start = 0, end = bytes.length < BUFFER - 1 ? bytes.length : BUFFER - 1;
			for (i in 0...end) {
				if (bytes[i] == byte && byte != 0) {
					pieces.push(decoded(bytes, start, i));
					start = i + 1;
					if (pieces.length + 1 == SPLIT) {
						end = start;
						break;
					}
				}
			}
			pieces.push(decoded(bytes, start, end));
		}
		if (count != null)
			count[0] = pieces.length;
		return pieces;
	}

	/** Returns where text is first found in other text, in UTF-8 bytes from the start, as `TextSubtext` accepts it.

		@param text  The text searched.
		@param find  The text found; empty text is found at 0.
		@return  The position, in bytes; -1 when it isn't there or either is null. */
	static function TextFindIndex(text:String, find:String):Int {
		if (text == null || find == null)
			return -1;
		var index = text.indexOf(find);
		return index < 0 ? -1 : TextLength(text.substr(0, index));
	}

	/** Returns text with its letters a to z converted to capitals.

		Other letters, as "é", are unchanged.

		@param text  The text.
		@return  The new text; empty for null text. */
	static function TextToUpper(text:String):String {
		var out = new StringBuf();
		if (text != null)
			for (codepoint in new haxe.iterators.StringIteratorUnicode(text))
				out.addChar(upper(codepoint));
		return out.toString();
	}

	/** Returns text with its capitals A to Z converted to lower case.

		Other letters, as "É", are unchanged.

		@param text  The text.
		@return  The new text; empty for null text. */
	static function TextToLower(text:String):String {
		var out = new StringBuf();
		if (text != null)
			for (codepoint in new haxe.iterators.StringIteratorUnicode(text))
				out.addChar(lower(codepoint));
		return out.toString();
	}

	/** Returns snake-case text in Pascal case: "hello_world" is "HelloWorld". See `TextToCamel` for creating camel case.

		Removes each run of underscores, and converts the first letter and the one after each run to capitals if they are a to z.

		The result is at most 1023 UTF-8 bytes.

		@param text  The text.
		@return  The new text; empty for null text. */
	static function TextToPascal(text:String):String {
		return joinedWords(text, true);
	}

	/** Returns Pascal- or camel-case text, or words, in snake case: "helloWorld" and "Hello World" are "hello_world".

		Converts each capital A to Z to lower case, with an underscore before it when it follows a letter a to z, or follows a capital
		and has a letter a to z after it. "HTTPServer" is "http_server".

		Converts each space to an underscore.

		Doesn't add an underscore at the start, or where the text so far ends in one.

		The result is at most 1023 UTF-8 bytes.

		@param text  The text.
		@return  The new text; empty for null text. */
	static function TextToSnake(text:String):String {
		var bytes = utf8(text), out = [];
		inline function at(k:Int)
			return k < bytes.length ? bytes[k] : 0;
		inline function isLower(c:Int)
			return c >= "a".code && c <= "z".code;
		inline function isUpper(c:Int)
			return c >= "A".code && c <= "Z".code;
		var j = 0;
		while (out.length < BUFFER - 1 && at(j) != 0) {
			var c = at(j);
			if (c == " ".code) {
				if (out.length > 0 && out[out.length - 1] != "_".code)
					out.push("_".code);
			} else if (isUpper(c)) {
				if (out.length > 0 && out[out.length - 1] != "_".code) {
					var before = at(j - 1), after = at(j + 1);
					if ((isLower(before) || (isUpper(before) && isLower(after))) && out.length < BUFFER - 2)
						out.push("_".code);
				}
				out.push(c + 32);
			} else
				out.push(c);
			j++;
		}
		return decoded(out, 0, out.length);
	}

	/** Returns snake-case text in camel case: "hello_world" is "helloWorld". See `TextToPascal` for creating Pascal case.

		Removes each run of underscores, and converts the letter after each run to a capital if it is a to z.

		Converts the first letter to lower case if it is A to Z.

		The result is at most 1023 UTF-8 bytes.

		@param text  The text.
		@return  The new text; empty for null text. */
	static function TextToCamel(text:String):String {
		return joinedWords(text, false);
	}

	/** Returns the whole number text starts with: an optional "+" or "-", then the digits up to the first character that isn't one.

		Doesn't skip anything, not even spaces.

		A number past 32 bits wraps.

		@param text  The text.
		@return  The number; 0 when it doesn't start with one, or for null text. */
	static function TextToInteger(text:String):Int {
		if (text == null)
			return 0;
		var value = 0, sign = 1, i = 0;
		var codepoints = [for (c in new haxe.iterators.StringIteratorUnicode(text)) c];
		if (codepoints.length > 0 && (codepoints[0] == "+".code || codepoints[0] == "-".code)) {
			if (codepoints[0] == "-".code)
				sign = -1;
			i++;
		}
		while (i < codepoints.length && codepoints[i] >= "0".code && codepoints[i] <= "9".code)
			value = (value * 10 + codepoints[i++] - "0".code) | 0;
		return (value * sign) | 0;
	}

	/** Returns the number text starts with: an optional "+" or "-", digits, then a "." and more digits.

		Doesn't read an exponent, as in "1e3", and doesn't skip anything.

		Computed in 32-bit floats, digit by digit, as raylib computes it: "0.1" is 0.100000001490116.

		@param text  The text.
		@return  The number; 0 when it doesn't start with one, or for null text. */
	static function TextToFloat(text:String):Float {
		if (text == null)
			return 0;
		inline function f32(x:Float):Float
			return haxe.io.FPHelper.i32ToFloat(haxe.io.FPHelper.floatToI32(x));
		var value = 0., sign = 1., i = 0;
		var codepoints = [for (c in new haxe.iterators.StringIteratorUnicode(text)) c];
		inline function digit(at:Int)
			return at < codepoints.length && codepoints[at] >= "0".code && codepoints[at] <= "9".code;
		if (codepoints.length > 0 && (codepoints[0] == "+".code || codepoints[0] == "-".code)) {
			if (codepoints[0] == "-".code)
				sign = -1;
			i++;
		}
		while (digit(i))
			value = f32(f32(value * 10) + (codepoints[i++] - "0".code));
		if (i < codepoints.length && codepoints[i++] == ".".code) {
			var divisor = 10.;
			while (digit(i)) {
				value = f32(value + f32((codepoints[i++] - "0".code) / divisor));
				divisor = f32(divisor * 10);
			}
		}
		return value * sign;
	}

	// ---- Codepoints ----

	/** Returns the text of characters.

		@param codepoints  The characters' codes.
		@param length  How many of them.
		@return  The text; a code past 0x10FFFF doesn't add anything. */
	static function LoadUTF8(codepoints:Array<Int>, length:Int):String {
		var bytes = [];
		for (i in 0...length)
			encode(codepoints[i], bytes);
		return decoded(bytes, 0, bytes.length);
	}

	/** Doesn't do anything, since the garbage collector frees text from `LoadUTF8`.

		@param text  The text. */
	static function UnloadUTF8(text:String):Void {}

	/** Returns the codes of text's characters.

		@param text  The text.
		@param count  Receives how many there are, at its index 0; 0 for null text.
		@return  The codes; null for null text. */
	static function LoadCodepoints(text:String, count:Array<Int>):Array<Int> {
		if (text == null) {
			if (count != null)
				count[0] = 0;
			return null;
		}
		var bytes = utf8(text), codepoints = [], size = [0], i = 0;
		while (i < bytes.length) {
			codepoints.push(next(bytes, i, size));
			i += size[0];
		}
		if (count != null)
			count[0] = codepoints.length;
		return codepoints;
	}

	/** Doesn't do anything, since the garbage collector frees codes from `LoadCodepoints`.

		@param codepoints  The codes. */
	static function UnloadCodepoints(codepoints:Array<Int>):Void {}

	/** Returns how many characters text contains: "héllo→" contains 6, in 9 bytes.

		@param text  The text.
		@return  The count; 0 for null text. */
	static function GetCodepointCount(text:String):Int {
		var bytes = utf8(text), size = [0], i = 0, count = 0;
		while (i < bytes.length) {
			next(bytes, i, size);
			i += size[0];
			count++;
		}
		return count;
	}

	/** Returns the code of text's first character, checking its UTF-8 bytes as RFC 3629 has them. See `GetCodepointNext` for reading
		the character without the check.

		@param text  The text.
		@param codepointSize  Receives the character's length in UTF-8 bytes, at its index 0: what to move past it by; 1 for empty or
			null text.
		@return  The code; 0 for empty text, '?' (0x3F) for null text. */
	static function GetCodepoint(text:String, codepointSize:Array<Int>):Int {
		var bytes = utf8(text, 4), size = [1];
		var codepoint = text == null ? "?".code : checked(bytes, size);
		if (codepointSize != null)
			codepointSize[0] = size[0];
		return codepoint;
	}

	/** Returns the code of text's first character. See `GetCodepoint` for checking its UTF-8 bytes as RFC 3629 has them.

		@param text  The text.
		@param codepointSize  Receives the character's length in UTF-8 bytes, at its index 0: what to move past it by, as in
			`TextSubtext(text, codepointSize[0], TextLength(text))`; 1 for empty or null text.
		@return  The code; 0 for empty text, '?' (0x3F) for null text. */
	static function GetCodepointNext(text:String, codepointSize:Array<Int>):Int {
		var bytes = utf8(text, 4), size = [1];
		var codepoint = text == null ? "?".code : next(bytes, 0, size);
		if (codepointSize != null)
			codepointSize[0] = size[0];
		return codepoint;
	}

	/** Returns the code of text's last character.

		`GetCodepointPrevious(TextSubtext(text, 0, position), size)` returns the character before a position.

		@param text  The text.
		@param codepointSize  Receives the character's length in UTF-8 bytes, at its index 0: what to move back by; 1 for empty or null
			text.
		@return  The code; '?' (0x3F) for empty or null text. */
	static function GetCodepointPrevious(text:String, codepointSize:Array<Int>):Int {
		var bytes = utf8(text), i = bytes.length, size = [1];
		do
			i-- while (i >= 0 && bytes[i] & 0xC0 == 0x80);
		var codepoint = "?".code;
		if (i >= 0) {
			var found = [0];
			codepoint = next(bytes, i, found);
			if (codepoint != 0)
				size[0] = found[0];
		}
		if (codepointSize != null)
			codepointSize[0] = size[0];
		return codepoint;
	}

	/** Returns a character as text.

		@param codepoint  The character's code.
		@param utf8Size  Receives its length in UTF-8 bytes, at its index 0; 0 for a code past 0x10FFFF.
		@return  The text; empty for a code past 0x10FFFF. */
	static function CodepointToUTF8(codepoint:Int, utf8Size:Array<Int>):String {
		var bytes = [];
		encode(codepoint, bytes);
		if (utf8Size != null)
			utf8Size[0] = bytes.length;
		return decoded(bytes, 0, bytes.length);
	}

	// Text's UTF-8 bytes, as raylib stores it; with most, only as many characters as reach it.
	static function utf8(text:String, most = 0x7FFFFFFF):Array<Int> {
		var bytes = [];
		if (text != null)
			for (codepoint in new haxe.iterators.StringIteratorUnicode(text)) {
				if (bytes.length >= most)
					break;
				encode(codepoint, bytes);
			}
		return bytes;
	}

	// raylib's CodepointToUTF8: a code's UTF-8 bytes added to bytes, a negative one's low byte; a code past 0x10FFFF isn't added.
	static function encode(codepoint:Int, bytes:Array<Int>):Void {
		if (codepoint <= 0x7F)
			bytes.push(codepoint & 0xFF);
		else if (codepoint <= 0x7FF) {
			bytes.push(((codepoint >> 6) & 0x1F) | 0xC0);
			bytes.push((codepoint & 0x3F) | 0x80);
		} else if (codepoint <= 0xFFFF) {
			bytes.push(((codepoint >> 12) & 0x0F) | 0xE0);
			bytes.push(((codepoint >> 6) & 0x3F) | 0x80);
			bytes.push((codepoint & 0x3F) | 0x80);
		} else if (codepoint <= 0x10FFFF) {
			bytes.push(((codepoint >> 18) & 0x07) | 0xF0);
			bytes.push(((codepoint >> 12) & 0x3F) | 0x80);
			bytes.push(((codepoint >> 6) & 0x3F) | 0x80);
			bytes.push((codepoint & 0x3F) | 0x80);
		}
	}

	// raylib's GetCodepointNext on bytes from i, a byte past their end read as C's terminating 0; size receives the bytes it read, 1 for
	// a malformed one, read as '?'.
	static function next(bytes:Array<Int>, i:Int, size:Array<Int>):Int {
		inline function at(k:Int)
			return i + k < bytes.length ? bytes[i + k] : 0;
		inline function tail(k:Int)
			return at(k) & 0xC0 == 0x80;
		var b = at(0);
		size[0] = 1;
		if (b & 0xF8 == 0xF0) {
			if (!tail(1) || !tail(2) || !tail(3))
				return "?".code;
			size[0] = 4;
			return ((b & 0x07) << 18) | ((at(1) & 0x3F) << 12) | ((at(2) & 0x3F) << 6) | (at(3) & 0x3F);
		}
		if (b & 0xF0 == 0xE0) {
			if (!tail(1) || !tail(2))
				return "?".code;
			size[0] = 3;
			return ((b & 0x0F) << 12) | ((at(1) & 0x3F) << 6) | (at(2) & 0x3F);
		}
		if (b & 0xE0 == 0xC0) {
			if (!tail(1))
				return "?".code;
			size[0] = 2;
			return ((b & 0x1F) << 6) | (at(1) & 0x3F);
		}
		return b & 0x80 == 0 ? b : "?".code;
	}

	// raylib's GetCodepoint on bytes from 0, which checks each sequence as RFC 3629 has it; size receives the bytes it read.
	static function checked(bytes:Array<Int>, size:Array<Int>):Int {
		inline function at(k:Int)
			return k < bytes.length ? bytes[k] : 0;
		inline function bad(k:Int)
			return at(k) == 0 || at(k) >> 6 != 2;
		var octet = at(0), codepoint = "?".code;
		size[0] = 1;
		if (octet <= 0x7F)
			return octet;
		if (octet & 0xE0 == 0xC0) {
			if (bad(1)) {
				size[0] = 2;
				return codepoint;
			}
			if (octet >= 0xC2 && octet <= 0xDF) {
				codepoint = ((octet & 0x1F) << 6) | (at(1) & 0x3F);
				size[0] = 2;
			}
		} else if (octet & 0xF0 == 0xE0) {
			for (k in 1...3)
				if (bad(k)) {
					size[0] = k + 1;
					return "?".code;
				}
			if ((octet == 0xE0 && !(at(1) >= 0xA0 && at(1) <= 0xBF)) || (octet == 0xED && !(at(1) >= 0x80 && at(1) <= 0x9F))) {
				size[0] = 2;
				return codepoint;
			}
			codepoint = ((octet & 0xF) << 12) | ((at(1) & 0x3F) << 6) | (at(2) & 0x3F);
			size[0] = 3;
		} else if (octet & 0xF8 == 0xF0) {
			if (octet > 0xF4)
				return codepoint;
			for (k in 1...4)
				if (bad(k)) {
					size[0] = k + 1;
					return "?".code;
				}
			if ((octet == 0xF0 && !(at(1) >= 0x90 && at(1) <= 0xBF)) || (octet == 0xF4 && !(at(1) >= 0x80 && at(1) <= 0x8F))) {
				size[0] = 2;
				return codepoint;
			}
			codepoint = ((octet & 0x7) << 18) | ((at(1) & 0x3F) << 12) | ((at(2) & 0x3F) << 6) | (at(3) & 0x3F);
			size[0] = 4;
		}
		return codepoint > 0x10FFFF ? "?".code : codepoint;
	}

	// Text from bytes start to end, read as raylib reads them to draw: a malformed byte, or one of a character cut at end, is a '?', and
	// so is a code that a String can't store (a surrogate, one past 0x10FFFF).
	static function decoded(bytes:Array<Int>, start:Int, end:Int):String {
		var out = new StringBuf(), size = [0], i = 0;
		var piece = start == 0 && end == bytes.length ? bytes : bytes.slice(start, end);
		while (i < piece.length) {
			var codepoint = next(piece, i, size);
			out.addChar(codepoint > 0x10FFFF || (codepoint >= 0xD800 && codepoint <= 0xDFFF) ? "?".code : codepoint);
			i += size[0];
		}
		return out.toString();
	}

	// A letter a to z as a capital, anything else unchanged.
	static inline function upper(codepoint:Int):Int {
		return codepoint >= "a".code && codepoint <= "z".code ? codepoint - 32 : codepoint;
	}

	// A capital A to Z in lower case, anything else unchanged.
	static inline function lower(codepoint:Int):Int {
		return codepoint >= "A".code && codepoint <= "Z".code ? codepoint + 32 : codepoint;
	}

	// TextToPascal (capital) and TextToCamel, raylib 6.2's on the text's UTF-8 bytes: the first converted to a capital or lower case,
	// each run of underscores after it removed and the byte after the run converted to a capital, at most 1023 bytes written (5.5's
	// ended the text at an underscore not followed by a to z).
	static function joinedWords(text:String, capital:Bool):String {
		var bytes = utf8(text);
		if (bytes.length == 0)
			return "";
		inline function at(k:Int)
			return k < bytes.length ? bytes[k] : 0;
		var out = [capital ? upper(bytes[0]) : lower(bytes[0])], j = 1;
		while (out.length < BUFFER - 1 && at(j) != 0) {
			if (at(j) != "_".code)
				out.push(at(j));
			else {
				while (at(j) == "_".code)
					j++;
				if (at(j) == 0)
					break;
				out.push(upper(at(j)));
			}
			j++;
		}
		return decoded(out, 0, out.length);
	}
	#end
}
