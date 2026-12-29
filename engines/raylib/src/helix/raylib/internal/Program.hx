package helix.raylib.internal;

import haxe.io.Bytes;
import helix.platform.IGraphics;
import helix.services.shaders.Shader;
import helix.services.shaders.ShaderSnapshot;
import helix.services.shaders.ShaderUniform;
import helix.services.shaders.ShaderValues;

/** Represents a raylib shader on the GPU: its compiled shader (helix-services'), the values every draw through it reads (raylib shares a
	shader's uniforms between every material drawn with it), the textures set on it, its locations, and its pipelines. */
@:noCompletion
class Program {
	/** The attributes, as raylib names them, by slot; a matrix's other columns "". */
	public final attributes:Array<String>;

	/** The compiled shader. */
	public final shader:Shader;

	/** The values its uniforms contain, as `SetShaderValue` writes them. */
	public final values:ShaderValues;

	/** The texture at each slot by its id (`Texture2D.id`), set by `SetShaderValueTexture`; 0 when there isn't one. A draw binds its GPU
		handle (`bindTextures`), so a texture sent again after the GPU's context was restored is located by the draws after. */
	public final textures:Array<Int> = [];

	/** Locates a texture's GPU handle by its id (`Textures.handle`), set by `SetShaderValueTexture` with the first texture it sets, so
		an application that doesn't set any doesn't link any of the textures' sending; or by the first `LoadShadowmapRenderTexture`,
		which returns 0 for a render texture's own depth while it is drawn into. */
	public static var resolve:Null<Int->Int>;

	/** Writes the GPU handle of the texture at each slot (`resolve`), 0 for a slot without one, for a draw's own textures.

		@param out  The array written, from its start.
		@return  out. */
	public function bindTextures(out:Array<Int>):Array<Int> {
		out.resize(textures.length);
		for (slot => id in textures)
			out[slot] = id > 0 && resolve != null ? resolve(id) : 0;
		return out;
	}

	/** Whether the texture at each slot is a `samplerCube`, which only a cubemap binds to. */
	public final cubes:Array<Bool> = [];

	/** The texture unit each slot's sampler reads, as `SetShaderValue` sets it (raylib's skybox sets its `environmentMap` to
		`MATERIAL_MAP_CUBEMAP`), so `DrawMesh` binds the material's map of that index there; -1 until set. */
	public final units:Array<Int> = [];

	/** The slots of raylib's textures, -1 for one it doesn't declare. */
	public final texture0:Int;

	public final texture1:Int;
	public final texture2:Int;

	/** The slot of the bone palette a shader including `<helix/raylib/shaders/skinning.glsl>` declares, -1 for one that doesn't, -2 until
		`Skinning` first draws through it. */
	public var paletteSlot = -2;

	/** The draw's first bone in the palette, as that include declares it; null for a shader without it. */
	public var boneOffset:Null<ShaderUniform> = null;

	/** The uniforms of rlights' `lights` the scene's lights are written into (`SceneLights`), determined by its first lit draw; empty
		for a shader that doesn't declare any, null until looked for. */
	public var lightFields:Null<Array<Null<ShaderUniform>>>;

	/** The values `SceneLights` last wrote into the program's `lights`, a record of each slot, so a slot is written only when they
		change; null until written, and again once the application writes a uniform (`write`). */
	public var lightsWritten:Null<Array<Float>> = null;

	/** The uniforms of a material's values each draw writes (`Surfaces`), determined by its first draw once they're written; empty for a
		shader that doesn't declare any, null until looked for. */
	public var surfaceFields:Null<Array<Null<ShaderUniform>>>;

	/** The shadow variant of a compiled shader (`CompileShaderFile`): its vertex stage writing depth alone, null for a built-in shader. */
	public var casterSource:Null<helix.platform.ShaderSource>;

	/** The shadow pass's vertex stages in this one's place, as built-in shaders: the caster's and its skinned twin's; null for raylib's
		default vertex stage's (`Shadows`). An instanced twin's place each vertex by its instance. */
	public var casterShaders:Null<Array<Shader>>;

	/** Creates the program's instanced twin, drawn by `DrawMeshInstanced` in its place when it doesn't read instances' transforms itself
		(`LoadLightingShader` and `LoadPbrShader`); null for a program without one. */
	public var instancing:Null<Void->Program>;

	/** The instanced twin as a shader (`instancing`), created by the first instanced draw through the program; null until then. */
	public var instanced:Null<helix.raylib.Shader>;

	/** Whether the program is an instanced twin (`instancing`), or its shadow caster, whose skinned twin (`twin`) reads the instances'
		transforms too; unset, false. */
	public var drawsInstances:Bool;

	/** The shader the shadow pass draws through in this one's place, its program a twin of this one (`mirror`), created by the pass's
		first draw through it (`Shadows`); null until then. */
	public var caster:Null<helix.raylib.Shader>;

	/** Whether the program draws depth alone, the shadow pass's caster (`Shadows`), which its pipelines are created for; unset,
		false. */
	public var depthOnly:Bool;

	/** The platform's program handle. */
	public final handle:Int;

	/** Where its pipelines flip a draw into a render target: its clip scale's block slot and offset. */
	public final flipSlot:Int;

	public final flipOffset:Int;

	// Each location, as `GetShaderLocation` provides them: a uniform and an element, or a sampler's name.
	final locations:Array<{
		name:String,
		uniform:Null<ShaderUniform>,
		elementIndex:Int,
		sampler:String
	}> = [];
	final pipelines = new Map<String, Int>();
	final graphics:IGraphics;
	// raylib's own uniforms, written by each draw: null for one the shader doesn't declare.
	final mvp:Null<ShaderUniform>;
	final matModel:Null<ShaderUniform>;
	final matView:Null<ShaderUniform>;
	final matProjection:Null<ShaderUniform>;
	final matNormal:Null<ShaderUniform>;
	final colDiffuse:Null<ShaderUniform>;

	/** Creates the program on the GPU.

		@param graphics  The graphics.
		@param shader  The shader as compiled. */
	public function new(graphics:IGraphics, shader:Shader) {
		this.graphics = graphics;
		this.shader = shader;
		attributes = shader.source.attributes;
		handle = graphics.createShader(shader.source);
		values = new ShaderValues(shader);
		var place = shader.findUniformPlace(shader.getUniform("helix_clipScale"));
		flipSlot = place.blockSlot;
		flipOffset = place.offset;
		for (s in shader.samplers) {
			while (textures.length <= s.slot) {
				textures.push(0);
				cubes.push(false);
				units.push(-1);
			}
			cubes[s.slot] = s.kind == Cube;
		}
		texture0 = slotOf("texture0");
		texture1 = slotOf("texture1");
		texture2 = slotOf("texture2");
		mvp = shader.findUniform("mvp");
		matModel = shader.findUniform("matModel");
		matView = shader.findUniform("matView");
		matProjection = shader.findUniform("matProjection");
		matNormal = shader.findUniform("matNormal");
		colDiffuse = shader.findUniform("colDiffuse");
	}

	function slotOf(name:String):Int {
		var s = shader.findSampler(name);
		return s == null ? -1 : s.slot;
	}

	/** Returns a uniform's or texture's location, as GL returns it: -1 for a name the shader doesn't declare, or declares and doesn't
		read. A path into an array (`lights[1].color`) has a location of its own.

		@param name  Its name.
		@return  The location, or -1. */
	public function locate(name:String):Int {
		for (i => l in locations)
			if (l.name == name)
				return i;
		var sampler = shader.findSampler(name);
		if (sampler != null) {
			if (!sampler.active)
				return -1;
			locations.push({
				name: name,
				uniform: null,
				elementIndex: 0,
				sampler: name
			});
			return locations.length - 1;
		}
		var path = shader.findUniformPath(name);
		if (path == null
			|| !path.uniform.active
			|| path.uniform.name == "helix_clipScale"
			|| path.uniform.name == "helix_fragCoordY")
			return -1;
		locations.push({
			name: name,
			uniform: path.uniform,
			elementIndex: path.elementIndex,
			sampler: ""
		});
		return locations.length - 1;
	}

	/** Returns whether a location is a texture's, and its slot.

		@param location  The location.
		@return  The texture's slot, or -1 for a uniform's location. */
	public function textureSlot(location:Int):Int {
		if (location < 0 || location >= locations.length || locations[location].sampler == "")
			return -1;
		return slotOf(locations[location].sampler);
	}

	/** Writes numbers to a uniform, from its element, as many whole elements as they contain (a matrix by columns), integers and bools
		as whole numbers, as GL's `glUniform` accepts them.

		@param location  Its location.
		@param numbers  The numbers, in GLSL's order. */
	public function write(location:Int, numbers:Array<Float>):Void {
		if (location < 0 || location >= locations.length || locations[location].uniform == null)
			return;
		var l = locations[location];
		// A uniform of lights may be written here: SceneLights writes each of its slots again at the next lit draw.
		lightsWritten = null;
		put(l.uniform, numbers, l.elementIndex);
		written[location] = numbers;
		for (t in twins)
			t.write(t.locate(l.name), numbers);
	}

	/** Configures a program as a twin of this one (a skinned version of a built-in shader, `Skinning`, `LoadLightingShader` and
		`LoadPbrShader`; the shadow pass's caster, `Shadows`): every uniform written here, and every one written after, is written there
		by name, and every texture and unit set here is set there, so a draw through the twin reads what the application set on this one.
		The skinned twin is `twin`.

		@param program  The twin. */
	public function mirror(program:Program):Void {
		if (program.shader.findSampler("bonePalette") != null)
			twin = program;
		twins.push(program);
		for (location => numbers in written)
			if (numbers != null)
				program.write(program.locate(locations[location].name), numbers);
		for (s in shader.samplers) {
			program.setTexture(program.slotOf(s.name), textures[s.slot]);
			program.setUnit(program.slotOf(s.name), units[s.slot]);
		}
	}

	/** Sets the texture at a slot, as `SetShaderValueTexture` does, and at its twins' slots of the same name (`mirror`).

		@param slot  The slot; the call is ignored for -1.
		@param texture  The texture's id, 0 when there isn't one. */
	public function setTexture(slot:Int, texture:Int):Void {
		if (slot < 0 || slot >= textures.length)
			return;
		textures[slot] = texture;
		for (t in twins)
			t.setTexture(t.slotOf(nameAt(slot)), texture);
	}

	/** Sets the texture unit a slot's sampler reads, as `SetShaderValue` on a sampler does, and its twin's of the same name (`mirror`).

		@param slot  The slot; the call is ignored for -1.
		@param unit  The unit: the material map of that index. */
	public function setUnit(slot:Int, unit:Int):Void {
		if (slot < 0 || slot >= units.length)
			return;
		units[slot] = unit;
		for (t in twins)
			t.setUnit(t.slotOf(nameAt(slot)), unit);
	}

	// The name of the sampler at a slot.
	function nameAt(slot:Int):String {
		for (s in shader.samplers)
			if (s.slot == slot)
				return s.name;
		return "";
	}

	// The numbers last written at each location, and the twins they are written to as well (mirror).
	final written:Array<Null<Array<Float>>> = [];
	final twins:Array<Program> = [];

	// Writes whole elements of numbers into a uniform from an element, past its end dropped.
	function put(u:ShaderUniform, numbers:Array<Float>, first:Int):Void {
		var size = u.type.componentCount * u.type.columnCount;
		var count = Std.int(numbers.length / size);
		if (first + count > u.elementCount)
			count = u.elementCount - first;
		if (count <= 0)
			return;
		if (u.type.integer)
			values.writeInts(u, [for (i in 0...count * size) Std.int(numbers[i])], first);
		else
			values.writeFloats(u, numbers.length == count * size ? numbers : numbers.slice(0, count * size), first);
	}

	/** Writes a uniform by name, or an element's or a field's by its path (`lights[1].intensity`), when the shader declares it, as
		`write` does.

		@param name  The uniform's name or path.
		@param numbers  The numbers. */
	public function writeNamed(name:String, numbers:Array<Float>):Void {
		var at = locate(name);
		if (at >= 0)
			write(at, numbers);
	}

	/** Returns the blocks a draw reads, raylib's own uniforms written first: the matrices and the diffuse color, each copied, as a draw is
		recorded and submitted when the frame is drawn.

		@param snapshot  The snapshot the blocks are copied into, its bytes reused when their sizes fit.
		@param model  The model's matrix.
		@param view  The view's.
		@param projection  The projection's.
		@param diffuse  The diffuse color, 0 to 1 each.
		@param mvpView  Optional. The view the mvp is computed with in place of `view` (an eye's, in stereo).
		@param mvpProjection  Optional. The projection it is computed with in place of `projection`.
		@return  The blocks' bytes, by stage and slot. */
	public function capture(snapshot:ShaderSnapshot, model:helix.math.Matrix4, view:helix.math.Matrix4, projection:helix.math.Matrix4, diffuse:Array<Float>,
			?mvpView:helix.math.Matrix4, ?mvpProjection:helix.math.Matrix4):Array<Null<Bytes>> {
		if (mvp != null) {
			helix.math.Matrix4.compose(model, mvpView != null ? mvpView : view, scratch);
			values.writeMatrix(mvp, helix.math.Matrix4.compose(scratch, mvpProjection != null ? mvpProjection : projection, composed));
		}
		if (matModel != null)
			values.writeMatrix(matModel, model);
		if (matView != null)
			values.writeMatrix(matView, view);
		if (matProjection != null)
			values.writeMatrix(matProjection, projection);
		if (matNormal != null) {
			var normal = scratch.copyFrom(model);
			normal.invert(normal);
			values.writeMatrix(matNormal, normal.transpose(normal));
		}
		if (colDiffuse != null)
			put(colDiffuse, diffuse, 0);
		values.capture(snapshot);
		return snapshot.uniforms;
	}

	// Matrices a capture composes into, so a draw doesn't allocate any.
	static final scratch = new helix.math.Matrix4();
	static final composed = new helix.math.Matrix4();

	/** Returns the pipeline drawing through the program in a way.

		@param key  The way, as a string, for the cache.
		@param make  Creates it. */
	public function pipeline(key:String, make:Void->Int):Int {
		if (!pipelines.exists(key))
			pipelines.set(key, make());
		return pipelines.get(key);
	}

	/** Returns the pipeline created for a way, or -1 when one isn't created yet, without creating one.

		@param key  The way, as `pipeline` accepts it. */
	public function cached(key:String):Int
		return pipelines.exists(key) ? pipelines.get(key) : -1;

	/** How many retain it (docs/DECISIONS.md 25): the application from `LoadShader` until `UnloadShader`, and each material using it. It
		is freed when the last releases it; the default program is never counted. */
	public var refs = 1;

	/** How many of `refs` are the application's own, from `LoadCompiledShaderAsync` or `LoadCompiledShaderFromMemory`, so `UnloadShader` on a material's copy releases one of those first. */
	public var held = 1;

	// What mapTextures populates for each draw, read as the draw is recorded, so one array serves every draw.
	static final drawn:Array<Int> = [];

	/** Returns the textures a draw binds, by slot: the material's maps, each at the sampler its location names (`locs`), or at its
		unit when its location doesn't name one. A program reading a material's values as well (the PBR shader's) writes them here.

		@param mesh  The mesh drawn.
		@param locs  The locations it is drawn by, by `SHADER_LOC_*`: its shader's, or a twin's own, all unset.
		@param material  The material.
		@return  The textures' handles, by slot; -1 for a slot that isn't bound. */
	public function mapTextures(mesh:helix.raylib.Mesh, locs:Array<Int>, material:helix.raylib.Material):Array<Int> {
		var textures = drawn;
		textures.resize(this.textures.length);
		for (i in 0...textures.length)
			textures[i] = -1;
		if (texture0 >= 0)
			textures[texture0] = Textures.handle(material.maps[0].texture.id);
		if (texture1 >= 0)
			textures[texture1] = Textures.handle(material.maps[1].texture.id);
		if (texture2 >= 0)
			textures[texture2] = Textures.handle(material.maps[2].texture.id);
		for (slot in 0...textures.length) {
			if (slot == texture0 || slot == texture1 || slot == texture2)
				continue;
			var unit = units[slot];
			for (i in 0...helix.raylib.Raylib.MATERIAL_MAP_BRDF + 1) {
				var location = locs[helix.raylib.Raylib.SHADER_LOC_MAP_DIFFUSE + i];
				if (location >= 0 && material.maps[i].texture.id > 0 && textureSlot(location) == slot)
					unit = i;
			}
			if (unit < 0 || unit >= helix.raylib.Raylib.MAX_MATERIAL_MAPS || material.maps[unit].texture.id <= 0)
				continue;
			var id = material.maps[unit].texture.id;
			var cube = unit == helix.raylib.Raylib.MATERIAL_MAP_CUBEMAP
				|| unit == helix.raylib.Raylib.MATERIAL_MAP_IRRADIANCE
				|| unit == helix.raylib.Raylib.MATERIAL_MAP_PREFILTER;
			// A texture bound as the other kind doesn't bind anything, as GL refuses it.
			textures[slot] = cube == Textures.isCube(id) ? Textures.handle(id) : 0;
		}
		return textures;
	}

	/** Gets its skinned twin (`mirror`), null when there isn't one: freed with it. */
	public var twin(default, null):Null<Program> = null;

	/** Frees the pipelines and the program, and its twins'. */
	public function dispose():Void {
		for (t in twins)
			t.dispose();
		for (p in pipelines)
			graphics.disposePipeline(p);
		graphics.disposeShader(handle);
	}
}
