import helix.formats.bmfont.BmFontFile;
import helix.services.tools.FontBaker;

/** Checks `FontBaker.bake` in a build: JetBrains Mono (helix-formats' `tests/assets`) baked at 20 as coverage, and at 20 and 32 as signed
	distances of printable ASCII, into build/tests/fonts while this test compiles, each font read back natively by the baker; then the
	files read here: each `.fnt`'s face, size, page and characters, and the distance field's line, the last. Executed by helix.py test
	--native on the interpreter, as the baker requires hxcpp. */
class FontBakerTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function main():Void {
		FontBaker.bake("libs/formats/tests/assets/JetBrainsMono-Regular.ttf", "build/tests/fonts", [20]);
		FontBaker.bake("libs/formats/tests/assets/JetBrainsMono-Regular.ttf", "build/tests/fonts", [20, 32], {
			name: "mono",
			codepoints: "32-126",
			distanceField: true
		});
		function read(name:String):BmFontFile {
			var path = 'build/tests/fonts/$name';
			check(sys.FileSystem.exists(path), '$path is written');
			return BmFontFile.read(sys.io.File.getContent(path), path);
		}
		var coverage = read("JetBrainsMono-Regular-20.fnt");
		check(coverage.face == "JetBrainsMono-Regular" && coverage.size == 20 && coverage.lineHeight == 20 && coverage.base == 15,
			"the coverage font: its face the font file's name, its size, line height and base");
		check(coverage.chars.length == 191
			&& coverage.fieldType == ""
			&& coverage.pages[0].path == "build/tests/fonts/JetBrainsMono-Regular-20.png",
			'printable ASCII and Latin-1 by default, as coverage, on its page: ${coverage.chars.length}');
		check(sys.FileSystem.exists(coverage.pages[0].path), "the page is written");
		for (size in [20, 32]) {
			var distance = read('mono-$size-distance.fnt');
			check(distance.face == "mono" && distance.size == size && distance.chars.length == 95,
				'the distance font at $size: its name, size and printable ASCII');
			check(distance.fieldType == "sdf" && distance.distanceRange == 4, 'the distance font at $size: msdf-bmfont-xml\'s sdf line, a range of 4');
			var lines = StringTools.trim(sys.io.File.getContent('build/tests/fonts/mono-$size-distance.fnt')).split("\n");
			check(StringTools.startsWith(lines[3], "chars count=") && StringTools.startsWith(lines[lines.length - 1], "distanceField "),
				'the distance font at $size: "chars count" after the page, as raylib reads it, and the distance field\'s line last');
		}
		var report = haxe.Json.stringify({passed: true, checks: checks});
		Sys.println(report);
	}
}
