package helix.gyre.macros;

#if macro
import haxe.io.Path;
import haxe.macro.Context;
import haxe.macro.Expr;
import helix.platform.tools.CommandException;
import helix.platform.tools.ShaderCompiler;
import helix.services.shaders.Shader;
import helix.services.shaders.ShaderMacros;
import sys.FileSystem;
import sys.io.File;

using StringTools;
#end

/** `Material3d.compileSurface`'s work while the application builds: an application's surface file compiled into Gyre's templates
	(`surface.vert` and `surface.frag`, in `helix/gyre/renderer/shaders/`), once for each of the programs a surface shader is drawn
	through, and each program's shader inserted into the application with `Shader.makeExpr`, its file written for `Shaders.watch`.

	The programs, in the order `SurfaceShaders` reads them: lit, unlit, lit skinned, unlit skinned, the shadows' caster, the skinned
	caster, lit through the shadows, lit skinned through the shadows, and those two with decals laid on them. Whether the file declares the optional `vertex` function is
	found by compiling it, not by reading its text: the file compiled with a `vertex` of its own name defined compiles only when the
	file doesn't declare one. A `vertex` declared with another signature stops the build, naming it. Whether its `surface` function
	discards is found the same way: its caster compiled with `discard` a name that isn't declared compiles only when the file doesn't
	discard. A file without a `vertex` and without a `discard` is compiled without the two casters, and its surfaces cast through Gyre's own (`ShadowPasses`), which
	draw their positions alone.

	A surface shader declares loose uniforms of type `float`, `vec3` or `vec4`, which a material's values set, and up to three textures, each
	`uniform sampler2D name;`, which its textures set. A block of its own, or a texture of another kind, stops the build, naming it. A
	texture is the fragment stage's alone, as an adapter binds a texture for one stage, so in the vertex stage each is written as a constant
	of its name, over stand-ins for the functions that read one (`surface.vert`), and a file whose `vertex` function reads one stops the
	build. The file declares each model's values as `instance uniform float flash;`
	(a `float`, a `vec3` or a `vec4`), four floats in all, written into each instance's record. An instance uniform isn't GLSL, so the file
	is preprocessed alone by glslang (`glslang -E`) and its instance uniforms read from the preprocessed tokens: each is written as a
	variable of the file's own, and the stages assign the record's values to them before the file's functions are called
	(`GYRE_INSTANCE_VALUES`). The file is preprocessed once for each stage of each program, with that program's defines and the stage's
	(`HELIX_VERTEX` or `HELIX_FRAGMENT`), so an `#ifdef` of one of them selects the same lines there as it does in any other shader. The
	preprocessed text is placed at the templates' marker line, its lines named as the file's (`#line`), so the compiler's errors name the
	file's lines. More than four floats, or another use of `instance`, stops the build, naming the file and the line. The instance
	uniforms are one record for each instance, so a file whose instance uniforms differ between its programs or stages stops the build
	too, naming both. */
@:noCompletion
class SurfaceCompiler {
	#if macro
	/** The marker line of the templates the file's include replaces. */
	static inline final MARKER = "// gyre: the surface file";

	/** Gyre's own uniforms, which the renderer writes. Every other uniform in `helix_uniforms` is the file's, but those the compiler and
		the platform's adapters write, whose names begin with `helix_`. */
	public static final OWN = [
		"viewProjection",
		"gyreTime",
		"surfaceColor",
		"surfaceMaterial",
		"surfaceEmissive",
		"surfaceMaps",
		"cameraPosition",
		"sunDirection",
		"sunColor",
		"lightLayers",
		"lightCounts",
		"lightViewX",
		"lightViewY",
		"lightViewW",
		"lightSlices",
		"lightVolumeCorner",
		"lightVolumeCells",
		"lightVolumeTiles",
		"lightVolumeLights",
		"gyreCasters",
		"gyreOutput",
		"gyreWhole",
		"gyreToned",
		"gyreMask",
		"gyreShadowPass",
		"skyLight",
		"groundLight",
		"gyreDecals",
		"gyreDecalCount",
		"gyreVertexTexture"
	];

	/** The most textures a file declares: those the adapters bind, 12, less the 9 of Gyre's a program has at most. A light volume's
		cells are a tenth in the last program alone, which a file with this many doesn't have (LAST_VOLUME). */
	static inline final MOST_TEXTURES = 3;

	/** The programs: each one's name in its file's path, and its defines. */
	static final PROGRAMS:Array<{name:String, defines:Array<String>}> = [
		{name: "lit", defines: ["GYRE_LIT"]},
		{name: "unlit", defines: []},
		{name: "lit_skinned", defines: ["GYRE_LIT", "GYRE_SKINNED"]},
		{name: "unlit_skinned", defines: ["GYRE_SKINNED"]},
		{name: "caster", defines: ["GYRE_SHADOW_PASS"]},
		{name: "caster_skinned", defines: ["GYRE_SHADOW_PASS", "GYRE_SKINNED"]},
		{name: "lit_shadowed", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS"]},
		{name: "lit_shadowed_skinned", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_SKINNED"]},
		{name: "lit_decals", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_DECALS"]},
		{name: "lit_decals_skinned", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_DECALS", "GYRE_SKINNED"]},
		{name: "lit_few_shadowed", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_FEW_SHADOWS"]},
		{name: "lit_few_shadowed_skinned", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_FEW_SHADOWS", "GYRE_SKINNED"]},
		{name: "lit_one_shadowed", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW"]},
		{
			name: "lit_one_shadowed_skinned",
			defines: [
				"GYRE_LIT",
				"GYRE_RECEIVES_SHADOWS",
				"GYRE_FEW_SHADOWS",
				"GYRE_ONE_SHADOW",
				"GYRE_SKINNED"
			]
		},
		{name: "lit_volume_few", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_FEW_SHADOWS", "GYRE_LIGHT_VOLUME"]},
		{
			name: "lit_volume_few_skinned",
			defines: [
				"GYRE_LIT",
				"GYRE_RECEIVES_SHADOWS",
				"GYRE_FEW_SHADOWS",
				"GYRE_LIGHT_VOLUME",
				"GYRE_SKINNED"
			]
		},
		{
			name: "lit_volume_one",
			defines: [
				"GYRE_LIT",
				"GYRE_RECEIVES_SHADOWS",
				"GYRE_FEW_SHADOWS",
				"GYRE_ONE_SHADOW",
				"GYRE_LIGHT_VOLUME"
			]
		},
		{
			name: "lit_volume_one_skinned",
			defines: [
				"GYRE_LIT",
				"GYRE_RECEIVES_SHADOWS",
				"GYRE_FEW_SHADOWS",
				"GYRE_ONE_SHADOW",
				"GYRE_LIGHT_VOLUME",
				"GYRE_SKINNED"
			]
		},
		{name: "lit_volume_decals", defines: ["GYRE_LIT", "GYRE_RECEIVES_SHADOWS", "GYRE_DECALS", "GYRE_LIGHT_VOLUME"]},
		{
			name: "lit_volume_decals_skinned",
			defines: [
				"GYRE_LIT",
				"GYRE_RECEIVES_SHADOWS",
				"GYRE_DECALS",
				"GYRE_LIGHT_VOLUME",
				"GYRE_SKINNED"
			]
		}
	];

	/** The expression of `Material3d.compileSurface(path)`: the programs' shaders registered as one surface shader, the first
		returned. */
	public static function compile(path:String, pos:Position):Expr {
		var file = ShaderMacros.file(path, pos);
		// The file as each stage of each program reads it. Readings of one preprocessed text are shared.
		var readings = new Map<String, InstanceReading>();
		var reading = (program:Int, stage:String) -> {
			var defines = PROGRAMS[program].defines.concat([stage]);
			var key = defines.join(" ");
			var found = readings.get(key);
			if (found == null) {
				found = readInstances(path, file.name, file.text, defines);
				if (found.error != null)
					Context.error(found.error, pos);
				readings.set(key, found);
			}
			return found;
		};
		var first = reading(0, "HELIX_VERTEX");
		for (program in 0...PROGRAMS.length)
			for (stage in ["HELIX_VERTEX", "HELIX_FRAGMENT"]) {
				var other = reading(program, stage);
				if (other.assignment != first.assignment)
					Context.error('gyre: $path: its instance uniforms differ between its programs: ${declared(first)} in the ${PROGRAMS[0].name} program\'s vertex stage, ${declared(other)} in the ${PROGRAMS[program].name} program\'s ${stage == "HELIX_VERTEX" ? "vertex" : "fragment"} stage. A shader\'s instance uniforms are one record for each instance, declared outside #if',
						pos);
			}
		var vertexTemplate = template("surface.vert"),
			fragmentTemplate = template("surface.frag");
		var vertexText = (program:Int) -> place(vertexTemplate, "surface.vert", file.name, reading(program, "HELIX_VERTEX").text, first.assignment);
		var fragmentText = (program:Int) -> place(fragmentTemplate, "surface.frag", file.name, reading(program, "HELIX_FRAGMENT").text, first.assignment);
		var hook = declaresVertex(file.name, vertexTemplate, first.text, first.assignment, pos);
		// A file that leaves its vertices where they are and its pixels drawn casts the shadow its mesh does.
		var plain = !hook
			&& !discards(file.name, vertexText(CASTER), fragmentTemplate, reading(CASTER, "HELIX_FRAGMENT").text, first.assignment);
		var asset = Path.withoutExtension(path);
		var texture = ~/\buniform\s+sampler2D\b/g;
		var full = texture.split(reading(LAST_VOLUME, "HELIX_FRAGMENT").text).length > MOST_TEXTURES;
		var shaders = [
			for (i => program in PROGRAMS)
				plain
			&& program.defines.indexOf("GYRE_SHADOW_PASS") >= 0
			|| full
			&& i == LAST_VOLUME ? macro null : Shader.makeExpr({name: file.name, text: vertexText(i)}, {name: file.name, text: fragmentText(i)}, {
				defines: hook ? program.defines.concat(["GYRE_VERTEX_HOOK"]) : program.defines,
				check: check.bind(path),
				file: '$asset.${program.name}.shader'
			}, pos)];
		var names = first.names, sizes = first.sizes;
		addVolumes(path, shaders.splice(FIRST_VOLUME, shaders.length), pos);
		return macro @:pos(pos) @:privateAccess helix.gyre.renderer.SurfaceShaders.register($v{path}, [$a{shaders}], $v{names}, $v{sizes}, $v{hook});
	}

	// The programs that read a light volume registered by a class of their own, whose one field dead code elimination leaves out unless
	// the application links the light volumes.
	static function addVolumes(path:String, shaders:Array<Expr>, pos:Position):Void {
		var name = "Volumes_" + haxe.crypto.Md5.encode(path);
		var type = 'helix.gyre.renderer.$name';
		try {
			Context.getType(type);
			return;
		} catch (_:Dynamic) {}
		var made = macro class $name {
			@:ifFeature("helix.gyre.renderer.LightVolumes.install")
			static var added:Bool = @:privateAccess helix.gyre.renderer.SurfaceShaders.addVolumes($v{path}, () -> [$a{shaders}]);
		};
		made.pack = ["helix", "gyre", "renderer"];
		made.pos = pos;
		made.meta = [{name: ":noCompletion", pos: pos}];
		Context.defineType(made);
		Context.getType(type);
	}

	// The caster's place in PROGRAMS.
	static inline final CASTER = 4;
	// The place of the skinned program with decals and a light volume.
	static inline final LAST_VOLUME = 19;
	// The place of the first program that reads a light volume. They are compiled into an application that uses LightVolume3d alone.
	static inline final FIRST_VOLUME = 14;

	// A reading's instance uniforms as a file declares them, for a message.
	static function declared(reading:InstanceReading):String
		return reading.names.length == 0 ? "not any" : [
			for (i => name in reading.names)
				'${reading.sizes[i] == 1 ? "float" : reading.sizes[i] == 3 ? "vec3" : "vec4"} $name'
		].join(", ");

	/** The most floats a shader's instance uniforms contain: one vec4 of each instance's record. */
	static inline final INSTANCE_FLOATS = 4;

	/** Reads a surface file's instance uniforms from glslang's preprocessed text of it (`glslang -E`): its comments removed, its `#if`s
		resolved, its macros expanded and its includes inserted. The file is preprocessed alone, before it is placed in the templates, with
		the defines of the program and the stage it is read for. Each declaration is the tokens `instance uniform <float|vec3|vec4>
		<name> ;`, and any other use of `instance` is refused. A refusal names the file and the line, read from the text's `#line`
		markers.

		@param path  The file's path as the application names it, for messages.
		@param name  The file's full path, beside which its quoted includes resolve, or a name without a directory.
		@param text  The file's text.
		@param defines  Optional. The names defined as 1 while it is preprocessed: a program's, and its stage's. Empty by default.
		@return  The preprocessed text with each instance uniform written as a variable of the file's own (`float flash;`), its lines
			marked as the file's; the instance uniforms' names and sizes in floats, in their order in the record's vec4; the define that
			assigns a vec4 of the record's values to them (`GYRE_INSTANCE_VALUES`), empty without any; and why the file is refused, or null. */
	public static function readInstances(path:String, name:String, text:String, ?defines:Array<String>):InstanceReading {
		var preprocessed = preprocess(path, name, text, defines == null ? [] : defines);
		if (preprocessed.error != null)
			return refusal(text, preprocessed.error);
		var out = preprocessed.text;
		// The tokens outside directives, each its place in the text, its line and its file, the lines read from the #line markers.
		var tokens:Array<{
			word:String,
			at:Int,
			line:Int,
			file:String
		}> = [];
		var file = path, line = 1, at = 0;
		var marker = ~/^#line\s+(\d+)(?:\s+"([^"]*)")?/;
		var token = ~/[A-Za-z_][A-Za-z0-9_]*|[0-9][0-9A-Za-z_.]*|\S/;
		for (row in out.split("\n")) {
			if (row.ltrim().startsWith("#")) {
				if (marker.match(row.ltrim())) {
					line = Std.parseInt(marker.matched(1)) - 1;
					var named = marker.matched(2);
					if (named != null)
						file = named == preprocessed.source ? path : named;
				}
			} else {
				var from = 0;
				while (token.matchSub(row, from)) {
					var place = token.matchedPos();
					tokens.push({
						word: token.matched(0),
						at: at + place.pos,
						line: line,
						file: file
					});
					from = place.pos + place.len;
				}
			}
			at += row.length + 1;
			line++;
		}
		var vertexStage = defines != null && defines.indexOf("HELIX_VERTEX") >= 0;
		var textures = 0;
		var names:Array<String> = [], sizes:Array<Int> = [];
		var assigned = new StringBuf();
		var written = new StringBuf();
		var total = 0, copied = 0;
		var k = 0;
		while (k < tokens.length) {
			var t = tokens[k];
			if (~/^[iu]?sampler/.match(t.word) && k > 0 && tokens[k - 1].word == "uniform") {
				if (t.word != "sampler2D")
					return refusal(text, 'gyre: ${t.file}:${t.line}: it declares a ${t.word}. A surface shader\'s textures are each a uniform sampler2D');
				var words = [for (j in k + 1...k + 3) j < tokens.length ? tokens[j].word : ""];
				if (!~/^[A-Za-z_][A-Za-z0-9_]*$/.match(words[0]) || words[1] != ";")
					return refusal(text, 'gyre: ${t.file}:${t.line}: a texture is declared alone (uniform sampler2D noise;)');
				if (++textures > MOST_TEXTURES)
					return refusal(text,
						'gyre: ${t.file}:${t.line}: it declares more than $MOST_TEXTURES textures. A surface shader has $MOST_TEXTURES of its own at most');
				if (vertexStage) {
					// A constant in the texture's place, on its lines.
					written.add(out.substring(copied, tokens[k - 1].at));
					written.add('const   int       ${out.substring(t.at + t.word.length, tokens[k + 2].at)} = 0');
					copied = tokens[k + 2].at;
				}
				k += 3;
				continue;
			}
			if (t.word != "instance") {
				k++;
				continue;
			}
			var words = [for (j in k + 1...k + 5) j < tokens.length ? tokens[j].word : ""];
			if (words[0] != "uniform"
				|| (words[1] != "float" && words[1] != "vec3" && words[1] != "vec4")
				|| !~/^[A-Za-z_][A-Za-z0-9_]*$/.match(words[2])
				|| words[3] != ";")
				return refusal(text,
					'gyre: ${t.file}:${t.line}: an instance uniform is a float, a vec3 or a vec4 and its name, declared alone (instance uniform float flash;)');
			var size = words[1] == "float" ? 1 : words[1] == "vec3" ? 3 : 4;
			if (total + size > INSTANCE_FLOATS)
				return refusal(text,
					'gyre: ${t.file}:${t.line}: its instance uniforms contain ${total + size} floats. A shader\'s instance uniforms contain four floats in all (a float and a vec3, or one vec4)');
			assigned.add('${words[2]} = v.${"xyzw".substr(total, size)}; ');
			names.push(words[2]);
			sizes.push(size);
			total += size;
			// The words instance and uniform written as spaces, so the declaration is a variable of the file's own on its lines.
			for (word in [t, tokens[k + 1]]) {
				written.add(out.substring(copied, word.at));
				for (_ in 0...word.word.length)
					written.add(" ");
				copied = word.at + word.word.length;
			}
			k += 5;
		}
		written.add(out.substr(copied));
		return {
			text: written.toString(),
			names: names,
			sizes: sizes,
			assignment: names.length == 0 ? "" : '#define GYRE_INSTANCE_VALUES(v) ${assigned.toString()}\n',
			error: null
		};
	}

	// The file's text preprocessed by glslang alone, its quoted includes resolved beside it and then on the class paths: the text after
	// glslang's #version line, starting with a #line marker, its markers naming the file by its full path (source); or why it doesn't
	// preprocess, its errors naming the file.
	static function preprocess(path:String, name:String, text:String, defines:Array<String>):{text:String, source:String, error:Null<String>} {
		var scratch = helix.platform.tools.Scratch.make("gyre-surface-");
		var source = Path.join([scratch, "surface.frag"]);
		File.saveContent(source, '#version 330\n#line 1\n${text.replace("\r\n", "\n")}');
		var directory = Path.directory(name);
		var args = ["-E", "-P#extension GL_GOOGLE_include_directive : enable"];
		for (define in defines)
			args.push('-D$define=1');
		if (directory != "" && FileSystem.exists(directory) && FileSystem.isDirectory(directory))
			args.push('-I$directory');
		for (c in Context.getClassPath())
			args.push('-I${c == "" ? "." : c}');
		args.push(source);
		var run = try helix.platform.tools.Scratch.run(helix.platform.tools.ShaderTools.glslang(), args) catch (e:CommandException) {
			helix.platform.tools.Files.removeDirectory(scratch);
			return {text: "", source: source, error: 'gyre: $path: ${e.message}'};
		};
		helix.platform.tools.Files.removeDirectory(scratch);
		if (run.code != 0) {
			var lines = [
				for (l in '${run.out}${run.err}'.split("\n"))
					if (l.startsWith("ERROR:")) l.replace(source, path)
			];
			return {text: "", source: source, error: 'gyre: $path doesn\'t preprocess\n${lines.join("\n")}'};
		}
		var version = run.out.indexOf("#version");
		var after = version < 0 ? run.out : run.out.substr(run.out.indexOf("\n", version) + 1);
		var named = name.replace("\\", "/");
		return {text: after.replace('"$source"', '"$named"'), source: named, error: null};
	}

	// A refused file's reading: its text, without instance uniforms, and why.
	static function refusal(text:String, error:String):InstanceReading
		return {
			text: text,
			names: [],
			sizes: [],
			assignment: "",
			error: error
		};

	// One of Gyre's templates, in helix/gyre/renderer/shaders/.
	static function template(name:String):String
		return File.getContent(Context.resolvePath('helix/gyre/renderer/shaders/$name'));

	// A template, by its name in helix/gyre/renderer/shaders/, with the file's text and its instance uniforms' assignment at its marker
	// line: the text's lines counted from 1 and named for the file, and the template's after it as its own, so the compiler's errors
	// name the file's lines or the template's.
	static function place(template:String, templateName:String, fileName:String, text:String, assignment:String):String {
		var at = template.indexOf(MARKER);
		var before = template.substr(0, at);
		var after = template.substr(at + MARKER.length);
		if (after.startsWith("\n"))
			after = after.substr(1);
		var file = fileName.replace("\\", "/");
		return before + '#line 1 "$file"\n$text\n$assignment#line ${before.split("\n").length + 1} "helix/gyre/renderer/shaders/$templateName"\n' + after;
	}

	// Whether the file declares the vertex function: compiled with a constant of the function's name first, which compiles only when it
	// doesn't, then with the function called. A vertex function that can't be called as Gyre calls it stops the build. A file that
	// doesn't compile at all is left to the programs' compiles, which report its errors.
	static function declaresVertex(name:String, vertexTemplate:String, text:String, assignment:String, pos:Position):Bool {
		var clash = place(vertexTemplate, "surface.vert", name, '#define vertex gyreVertexName\nconst int gyreVertexName = 0;\n$text\n#undef vertex',
			assignment);
		if (compiles(name, clash, []))
			return false;
		var vertexText = place(vertexTemplate, "surface.vert", name, text, assignment);
		if (compiles(name, vertexText, ["GYRE_VERTEX_HOOK"]))
			return true;
		if (compiles(name, vertexText, []))
			Context.error('gyre: $name: its vertex function is declared as void vertex(inout vec3 position, inout vec3 normal)', pos);
		return false;
	}

	// Whether the file's surface function discards: its caster's fragment stage, with discard a name that isn't declared, compiles only
	// when the file doesn't discard. A file that doesn't compile at all counts as one that does, and the programs' compiles report its
	// errors.
	static function discards(name:String, vertexText:String, fragmentTemplate:String, text:String, assignment:String):Bool {
		var probe = place(fragmentTemplate, "surface.frag", name, '#define discard gyreDiscards\n$text\n#undef discard', assignment);
		try {
			ShaderCompiler.compileText({name: name, text: staged(vertexText, "HELIX_VERTEX")}, {name: name, text: staged(probe, "HELIX_FRAGMENT")}, {
				glsl410: false,
				sdlGpu: false,
				includeDirectories: [for (c in Context.getClassPath()) c == "" ? "." : c],
				defines: ["GYRE_SHADOW_PASS"],
				looseUniforms: true
			});
			return false;
		} catch (_:CommandException) {
			return true;
		}
	}

	// A stage's text with its own define after its version line.
	static function staged(text:String, define:String):String {
		var end = text.indexOf("\n") + 1;
		return text.substr(0, end) + '#define $define 1\n#line 2\n' + text.substr(end);
	}

	// Whether a vertex stage compiles, over a fragment stage that doesn't read it.
	static function compiles(name:String, vertex:String, defines:Array<String>):Bool {
		try {
			ShaderCompiler.compileText({name: name, text: vertex},
				{name: "probe.frag", text: "#version 330\nout vec4 c;\nvoid main() {\n    c = vec4(1.0);\n}\n"}, {
					glsl410: false,
					sdlGpu: false,
					includeDirectories: [for (c in Context.getClassPath()) c == "" ? "." : c],
					defines: defines.concat(["HELIX_VERTEX"]),
					looseUniforms: true
				});
			return true;
		} catch (_:CommandException) {
			return false;
		}
	}

	// Why a compiled program breaks a surface shader's rules, or null: a texture or a block of its own, or a uniform of another type
	// than float, vec3 or vec4, or an array.
	static function check(path:String, shader:Shader):Null<String> {
		var read = shader.findUniform("gyreVertexTexture");
		if (read != null && read.active)
			return 'gyre: $path reads a texture in its vertex function. A surface shader reads its textures in its surface function';
		for (u in shader.uniforms) {
			if (OWN.indexOf(u.name) >= 0 || u.name.startsWith("helix_"))
				continue;
			if (u.blockName != "helix_uniforms")
				return 'gyre: $path declares the block ${u.blockName}. A surface shader declares loose uniforms (uniform float flash;)';
			var type:String = u.type;
			if ((type != "float" && type != "vec3" && type != "vec4") || u.elementCount != 1)
				return
					'gyre: $path declares ${u.name} a ${u.type}${u.elementCount != 1 ? " array" : ""}. A surface shader\'s uniform is a float, a vec3 or a vec4, set by setFloat, setVector or setColor';
		}
		return null;
	}
	#end
}

/** A surface file as one stage of one program reads it (`SurfaceCompiler.readInstances`). */
@:noCompletion
typedef InstanceReading = {
	/** The preprocessed text, each instance uniform a variable of the file's own, its lines marked as the file's. A refused file's own
		text. */
	text:String,

	/** The instance uniforms' names, in their order in the record's vec4. */
	names:Array<String>,

	/** Each one's size in floats. */
	sizes:Array<Int>,

	/** The define that assigns a vec4 of the record's values to them (`GYRE_INSTANCE_VALUES`), empty without any. */
	assignment:String,

	/** Why the file is refused, or null. */
	error:Null<String>
}
