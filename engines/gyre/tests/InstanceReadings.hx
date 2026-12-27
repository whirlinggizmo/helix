/** Readings of surface files' instance uniforms by `SurfaceCompiler.readInstances`, created while the tests build, for `SurfaceTests`. */
class InstanceReadings {
	/** Returns the readings of five files, joined by `|`: the names and sizes of a file with a commented declaration, one under an
		`#ifdef` that is off and one under an `#ifdef` that is on, a macro as a name and as a type, and a declaration split across lines;
		its assignment; whether its text is the preprocessed one without the word `instance`; and the places of the refusals of a file with
		five floats, of one with two declarations on one line, of one with a mat4, and of one using `instance` as a name; and the names of a file that declares one under a stage's define, read without the define and with it; and a file's textures: its text in the vertex stage and in the fragment's, and the places of the
		refusals of a fourth and of two declared together.

		@return  The readings, as a string constant. */
	public static macro function read():haxe.macro.Expr {
		#if macro
		var read = helix.gyre.macros.SurfaceCompiler.readInstances;
		var text = [
			"// instance uniform vec4 commented;",
			"#define AMOUNT flash",
			"#define KIND vec3",
			"#ifdef OFF",
			"instance uniform vec4 off;",
			"#endif",
			"#define ON",
			"#ifdef ON",
			"instance uniform float AMOUNT;",
			"#endif",
			"/* instance uniform vec4 in a block */ instance",
			"  uniform KIND tone;",
			"uniform float plain;",
			""
		].join("\n");
		var good = read("good.glsl", "good.glsl", text);
		var crowded = read("crowded.glsl", "crowded.glsl", "// five floats\ninstance uniform vec4 a;\n\n#define B b\n\ninstance uniform float B;\n");
		var together = read("together.glsl", "together.glsl", "\ninstance uniform float a; instance uniform vec4 b;\n");
		var matrix = read("matrix.glsl", "matrix.glsl", "uniform float a;\ninstance uniform mat4 m;\n");
		var named = read("named.glsl", "named.glsl", "\n\nfloat instance = 1.0;\n");
		var staged = "#ifdef HELIX_FRAGMENT\ninstance uniform float inside;\n#endif\n";
		var without = read("staged.glsl", "staged.glsl", staged),
			with = read("staged.glsl", "staged.glsl", staged, ["HELIX_FRAGMENT"]);
		var textured = "uniform sampler2D noise;\nuniform\n  sampler2D   other ;\nvoid surface(inout Surface s) { s.alpha = texture(noise, s.uv).r; }\n";
		var vertexStage = read("textured.glsl", "textured.glsl", textured, ["HELIX_VERTEX"]),
			fragmentStage = read("textured.glsl", "textured.glsl", textured, ["HELIX_FRAGMENT"]);
		var fourth = read("fourth.glsl", "fourth.glsl", [for (i in 0...4) 'uniform sampler2D t$i;'].join("\n") + "\n");
		var pair = read("pair.glsl", "pair.glsl", "\nuniform sampler2D a, b;\n");
		var place = (error:Null<String>) -> error == null ? "accepted" : error.split(": ")[1];
		var result = [
			good.names.join(","),
			good.sizes.join(","),
			good.assignment,
			Std.string(good.error == null
				&& good.text.indexOf("instance") < 0
				&& good.text.indexOf("float flash;") >= 0
				&& good.text.indexOf("vec3 tone;") >= 0
				&& good.text.indexOf("off") < 0),
			place(crowded.error),
			place(together.error),
			place(matrix.error),
			place(named.error),
			Std.string(crowded.error != null && crowded.error.indexOf("contain 5 floats") >= 0),
			'${without.names.join(",")}/${with.names.join(",")}',
			Std.string(vertexStage.error == null
				&& vertexStage.text.indexOf("sampler2D") < 0
				&& ~/const\s+int\s+noise\s*= 0;/.match(vertexStage.text)
				&& ~/const\s+int\s+other\s*= 0;/.match(vertexStage.text)
				&& fragmentStage.text.indexOf("uniform sampler2D noise;") >= 0),
			place(fourth.error),
			place(pair.error)
		].join("|");
		return macro $v{result};
		#else
		return null;
		#end
	}
}
