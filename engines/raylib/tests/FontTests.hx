import haxe.io.Bytes;
import helix.raylib.*;
import helix.raylib.Raylib.*;
import helix.raylib.internal.Frame;
import helix.raylib.internal.Runtime;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.fonts.Fonts;
import helix.services.images.Images;
import helix.services.window.Window;

/** Checks the text functions when provided a null font, as an application's font is until its `...Async` load's `loaded` is called, on
	graphics that don't retain anything: the draws and `MeasureTextEx` refused, the reason logged the first time alone, not drawing
	anything and measuring 0 by 0; `IsFontValid` false; the glyph lookups returning index 0, an empty glyph and an empty rectangle; and a
	font without a texture drawn as the default font, as before. A BMFont whose .fnt has a `distanceField` line of msdf, mtsdf or an sdf
	of range 8, or fontgen's `sdf` line of psdf or msdf at its end, is loaded as raylib's LoadBMFont loads it, an ordinary glyph atlas,
	by `LoadFontAsync` and by `LoadFont` once ensured, while the services' `Fonts.loadBmFont` still refuses the same files. Executed by helix.py test on Node and natively. */
@:access(helix.raylib.internal.Frame)
@:access(helix.raylib.internal.Runtime)
class FontTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// The sprites a call adds to the frame.
	static function sprites(draw:Void->Void):Int {
		var before = Runtime.frame.sprites;
		draw();
		return Runtime.frame.sprites - before;
	}

	// Polls the services and calls the work left for later until done returns true.
	static function pump(done:Void->Bool):Void {
		for (_ in 0...1000) {
			if (done())
				return;
			Runtime.pollAll();
			var now = Runtime.waiting;
			Runtime.waiting = [];
			for (f in now)
				f();
		}
		throw "never completed";
	}

	// A BMFont whose .fnt names a distance field, loaded as raylib loads it: the line skipped, the page an ordinary glyph atlas.
	static function distanceFields():Void {
		var files = new FakeFileSystem(), decoder = new FakeImageDecoder();
		var head = 'info face="Field" size=8\ncommon lineHeight=10 base=8 scaleW=4 scaleH=4 pages=1\npage id=0 file="field_0.png"\n',
			chars = 'chars count=2\nchar id=65 x=0 y=0 width=3 height=4 xoffset=1 yoffset=2 xadvance=4 page=0 chnl=15\n'
				+ 'char id=66 x=1 y=1 width=2 height=2 xoffset=0 yoffset=3 xadvance=3 page=0 chnl=15\n';
		var fields = [
			"msdf" => "msdf distanceRange=4",
			"mtsdf" => "mtsdf distanceRange=4",
			"wide" => "sdf distanceRange=8"
		];
		for (name => field in fields)
			files.files.set('fonts/$name.fnt', Bytes.ofString(head + 'distanceField fieldType=$field\n' + chars));
		// fontgen for Heaps: Windows line ends, its sdf line last.
		for (mode in ["psdf", "msdf"]) {
			fields.set('fontgen-$mode', mode);
			files.files.set('fonts/fontgen-$mode.fnt',
				Bytes.ofString(StringTools.replace(head + chars, "\n", "\r\n") + 'kernings count=0\r\nsdf mode=$mode size=6'));
		}
		files.files.set("fonts/field_0.png", Bytes.ofString("4x4"));
		Runtime.assets = new Assets([new FileSystemSource(files)]);
		Runtime.decoding = new Images(decoder, Runtime.assets);
		Runtime.fontRasterizer = new FakeFontRasterizer();
		for (polled in ([files, decoder, Runtime.assets, Runtime.decoding] : Array<helix.platform.IPollable>))
			Runtime.polled.push(polled);

		function loaded(font:Font, name:String):Void {
			check(font != null && font.baseSize == 10 && font.glyphCount == 2, '$name: loaded, its line height and glyphs');
			check(font.glyphs[0].value == 65 && font.glyphs[0].offsetX == 1 && font.glyphs[0].offsetY == 2 && font.glyphs[0].advanceX == 4,
				'$name: a glyph as the .fnt places it');
			check(font.recs[1].x == 1 && font.recs[1].y == 1 && font.recs[1].width == 2 && font.recs[1].height == 2, '$name: a glyph\'s rectangle');
			check(font.texture.width == 4 && font.texture.height == 4, '$name: the page as the atlas');
		}
		for (name in fields.keys()) {
			var font:Font = null;
			LoadFontAsync('fonts/$name.fnt', f -> font = f, e -> throw '$name: $e');
			pump(() -> font != null);
			loaded(font, 'LoadFontAsync, $name');
		}
		var ensured = false;
		helix.raylib.extras.Assets.EnsureAssetAsync("fonts/mtsdf.fnt", () -> ensured = true, e -> throw e);
		pump(() -> ensured);
		loaded(LoadFont("fonts/mtsdf.fnt"), "LoadFont once ensured, mtsdf");

		// The services' own read refuses them still, naming the field.
		var fonts = new Fonts(Runtime.fontRasterizer, Runtime.assets, Runtime.decoding);
		for (name => named in [
			"msdf" => "msdf",
			"mtsdf" => "mtsdf",
			"wide" => "range of 8",
			"fontgen-psdf" => "psdf",
			"fontgen-msdf" => "msdf"
		]) {
			var why:String = null;
			fonts.loadBmFont('fonts/$name.fnt', _ -> throw 'the services loaded fonts/$name.fnt', m -> why = m);
			pump(() -> why != null);
			check(why.indexOf(named) >= 0, 'Fonts.loadBmFont refuses fonts/$name.fnt, by its $named: $why');
		}
	}

	static function main():Void {
		var warnings:Array<String> = [];
		SetTraceLogLevel(LOG_WARNING);
		SetTraceLogCallback((level, text) -> if (level == LOG_WARNING) warnings.push(text));
		var graphics = new CountingGraphics();
		Runtime.graphics = graphics;
		Runtime.frame = new Frame(graphics);
		var window = new FakeWindow();
		Runtime.window = window;
		Runtime.events = new FakeEvents();
		Runtime.screen = new Window(window, Runtime.events);
		Runtime.frame.begin(64, 64);
		var none:Font = null, at = new Vector2(0, 0);

		var drawn = sprites(() -> DrawTextEx(GetFontDefault(), "Hi", at, 10, 1, WHITE));
		check(drawn == 2, 'two letters in the default font: $drawn');
		check(sprites(() -> DrawTextEx(new Font(), "Hi", at, 10, 1, WHITE)) == drawn, "a font without a texture draws as the default font");
		check(warnings.length == 0, 'a font without a texture doesn\'t log anything: $warnings');

		check(sprites(() -> DrawTextEx(none, "Hi", at, 10, 1, WHITE)) == 0, "DrawTextEx: a null font doesn't draw anything");
		check(warnings.length == 1
			&& warnings[0] == "FONT: DrawTextEx refused: the font is null. An asynchronously loaded font is invalid until its loaded callback is called.",
			'the refusal, logged: $warnings');
		check(sprites(() -> DrawTextPro(none, "Hi", at, at, 30, 10, 1, WHITE)) == 0, "DrawTextPro");
		check(sprites(() -> DrawTextCodepoint(none, "H".code, at, 10, WHITE)) == 0, "DrawTextCodepoint");
		check(sprites(() -> DrawTextCodepoints(none, ["H".code, "i".code], 2, at, 10, 1, WHITE)) == 0, "DrawTextCodepoints");
		var size = MeasureTextEx(none, "Hi", 10, 1);
		check(size.x == 0 && size.y == 0, 'MeasureTextEx: 0 by 0: $size');
		check(warnings.length == 1, 'logged the first time alone, as text is drawn each frame: $warnings');

		check(!IsFontValid(none), "IsFontValid: false for null");
		check(GetGlyphIndex(none, "H".code) == 0, "GetGlyphIndex: 0");
		var glyph = GetGlyphInfo(none, "H".code);
		check(glyph != null && glyph.value == 0 && glyph.advanceX == 0, "GetGlyphInfo: an empty glyph");
		var rec = GetGlyphAtlasRec(none, "H".code);
		check(rec != null && rec.width == 0 && rec.height == 0, "GetGlyphAtlasRec: an empty rectangle");
		check(GetGlyphInfo(GetFontDefault(), "H".code).value == "H".code, "a valid font's glyph, as before");

		// With an out: populated and returned, zeroed where the result is 0 by 0.
		var measured = new Vector2(3, 3);
		check(MeasureTextEx(none, "Hi", 10, 1, measured) == measured
			&& measured.x == 0
			&& measured.y == 0, 'MeasureTextEx: out zeroed: $measured');
		var font = GetFontDefault(),
			alone = MeasureTextEx(font, "Hi\nthere", 10, 1);
		check(MeasureTextEx(font, "Hi\nthere", 10, 1, measured) == measured
			&& measured != alone
			&& measured.x == alone.x
			&& measured.y == alone.y,
			'MeasureTextEx: out populated as a new vector is: $measured');
		var atlas = new Rectangle(9, 9, 9, 9);
		check(GetGlyphAtlasRec(none, "H".code, atlas) == atlas
			&& atlas.x == 0
			&& atlas.y == 0
			&& atlas.width == 0
			&& atlas.height == 0,
			"GetGlyphAtlasRec: out zeroed");
		var own = font.recs[GetGlyphIndex(font, "H".code)],
			copied = GetGlyphAtlasRec(font, "H".code);
		check(GetGlyphAtlasRec(font, "H".code, atlas) == atlas
			&& atlas.x == own.x
			&& atlas.y == own.y
			&& atlas.width == own.width
			&& atlas.height == own.height,
			"GetGlyphAtlasRec: out populated with the glyph's rectangle");
		copied.width = -1;
		check(copied != own && own.width == atlas.width, "GetGlyphAtlasRec: a copy, changed without changing the font");

		distanceFields();

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
