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
	caster, lit through the shadows, and lit skinned through the shadows. Whether the file declares the optional `vertex` function is
	found by compiling it, not by reading its text: the file compiled with a `vertex` of its own name defined compiles only when the
	file doesn't declare one. A `vertex` declared with another signature stops the build, naming it.

	A surface shader declares loose uniforms of type `float`, `vec3` or `vec4`, which a material's and a model's values set, and
	doesn't declare a texture or a block of its own: either stops the build, naming it. */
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
		"cameraPosition",
		"lightPositions",
		"lightDirections",
		"lightColors",
		"lightCones",
		"skyLight",
		"groundLight",
		"lightCount",
		"shadowMatrices",
		"shadowCasters"
	];

	/** Gyre's own textures. */
	static final TEXTURES = ["surfaceTexture", "bonePalette", "shadowMap"];

	/** The programs: each one's name in its file's path, and its defines. */
	static final PROGRAMS:Array<{name:String, defines:Array<String>}> = [
		{name: "lit", defines: ["GYRE_LIT"]},
		{name: "unlit", defines: []},
		{name: "lit_skinned", defines: ["GYRE_LIT", "GYRE_SKINNED"]},
		{name: "unlit_skinned", defines: ["GYRE_SKINNED"]},
		{name: "caster", defines: ["GYRE_CASTER"]},
		{name: "caster_skinned", defines: ["GYRE_CASTER", "GYRE_SKINNED"]},
		{name: "lit_shadowed", defines: ["GYRE_LIT", "GYRE_SHADOWED"]},
		{name: "lit_shadowed_skinned", defines: ["GYRE_LIT", "GYRE_SHADOWED", "GYRE_SKINNED"]}
	];

	/** The expression of `Material3d.compileSurface(path)`: the eight programs' shaders registered as one surface shader, the first
		returned. */
	public static function compile(path:String, pos:Position):Expr {
		var file = ShaderMacros.file(path, pos);
		var vertexTemplate = template("surface.vert"),
			fragmentTemplate = template("surface.frag");
		var include = '#include "${Path.withoutDirectory(file.name)}"';
		var vertexText = vertexTemplate.replace(MARKER, include),
			fragmentText = fragmentTemplate.replace(MARKER, include);
		var hook = declaresVertex(file, vertexText, pos);
		var asset = Path.withoutExtension(path);
		var shaders = [
			for (program in PROGRAMS)
				Shader.makeExpr({name: file.name, text: vertexText}, {name: file.name, text: fragmentText}, {
					defines: hook ? program.defines.concat(["GYRE_VERTEX_HOOK"]) : program.defines,
					check: check.bind(path),
					file: '$asset.${program.name}.shader'
				}, pos)
		];
		return macro @:pos(pos) @:privateAccess helix.gyre.renderer.SurfaceShaders.register([$a{shaders}]);
	}

	// One of Gyre's templates, in helix/gyre/renderer/shaders/.
	static function template(name:String):String
		return File.getContent(Context.resolvePath('helix/gyre/renderer/shaders/$name'));

	// Whether the file declares the vertex function: compiled with a constant of the function's name first, which compiles only when it
	// doesn't, then with the function called. A vertex function that can't be called as Gyre calls it stops the build. A file that
	// doesn't compile at all is left to the programs' compiles, which report its errors.
	static function declaresVertex(file:{name:String, text:String}, vertexText:String, pos:Position):Bool {
		var clash = vertexText.replace('#include "${Path.withoutDirectory(file.name)}"',
			'#define vertex gyreVertexName\nconst int gyreVertexName = 0;\n#include "${Path.withoutDirectory(file.name)}"\n#undef vertex');
		if (compiles(file.name, clash, []))
			return false;
		if (compiles(file.name, vertexText, ["GYRE_VERTEX_HOOK"]))
			return true;
		if (compiles(file.name, vertexText, []))
			Context.error('gyre: ${file.name}: its vertex function is declared as void vertex(inout vec3 position, inout vec3 normal)', pos);
		return false;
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
		for (s in shader.samplers)
			if (TEXTURES.indexOf(s.name) < 0)
				return 'gyre: $path declares the texture ${s.name}. A surface shader reads the material\'s texture through s.albedo and s.alpha';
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
