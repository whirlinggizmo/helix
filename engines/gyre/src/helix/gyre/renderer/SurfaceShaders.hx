package helix.gyre.renderer;

import helix.gyre.Performance;
import helix.services.shaders.Shader;

/** The surface shaders: each compiled by `Material3d.compileSurface` into fourteen programs, and six more that read a light volume (`SurfaceCompiler`), registered here by the
	first, which is the shader `compileSurface` returns: lit, unlit, lit skinned, unlit skinned, the shadows' caster, the skinned caster,
	lit through the shadows, lit skinned through the shadows, and those two with decals laid on them. A file that leaves its vertices where they are and its pixels drawn doesn't have the two
	casters (null), and its surfaces cast through `ShadowPasses`' own.

	A surface shader's GPU copy is its programs, by its resource's handle: each program created at its first draw with its own
	pipelines, disposed with the resource's release, and disposed when its shader is replaced in place (`Shader.reloadListeners`), so the
	next draw creates it again from the new program. A draw of a surface writes the seconds played (`gyre_time()`) and each of the file's
	uniforms: the material's value of that name, or 0. Each instance's record contains the file's instance uniforms (`instanceValues`):
	the model's value of each name, its skeleton's owner's (`Model3d.bindSkeleton`), the material's, or 0. In a build that writes its shaders' files (`-D
	helix-asset-directory`, a development build), each program is watched (`Shaders.watch`) and replaced at the frame's start.

	Installed by the first `Resources.createShader`, which sets the models' pass's hooks, so an application without a surface shader
	doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class SurfaceShaders {
	// The programs, by their index.
	static inline final LIT = 0;
	static inline final UNLIT = 1;
	static inline final LIT_SKINNED = 2;
	static inline final UNLIT_SKINNED = 3;
	static inline final CASTER = 4;
	static inline final CASTER_SKINNED = 5;
	static inline final SHADOWED = 6;
	static inline final SHADOWED_SKINNED = 7;
	static inline final DECALED = 8;
	static inline final DECALED_SKINNED = 9;
	static inline final FEW_SHADOWED = 10;
	static inline final FEW_SHADOWED_SKINNED = 11;
	static inline final ONE_SHADOWED = 12;
	static inline final ONE_SHADOWED_SKINNED = 13;
	// The lit programs that read a light volume's cells: for few casting lights, for one, and with decals, which is drawn for more casting lights too. The
	// last is null for a shader with every texture it can have.
	static inline final VOLUME_FEW = 14;
	static inline final VOLUME_ONE = 16;
	static inline final VOLUME_DECALED = 18;
	static inline final PROGRAMS = 20;

	// The programs that read a light volume, by the shader's path, each created at its first use, and the paths by the shaders' first. An application
	// that doesn't use LightVolume3d doesn't link the programs (SurfaceCompiler.addVolumes).
	static final volumes = new Map<String, Void->Array<Null<Shader>>>();
	static final paths = new haxe.ds.ObjectMap<Shader, String>();

	static function addVolumes(path:String, create:Void->Array<Null<Shader>>):Bool {
		volumes.set(path, create);
		return true;
	}

	// A surface shader's programs' shaders, with those that read a light volume, added at the first draw in one.
	static function volumeSet(shader:Shader):Null<Array<Null<Shader>>> {
		var set = sets.get(shader);
		if (set != null && set.length == VOLUME_FEW)
			for (added in volumes.get(paths.get(shader))())
				set.push(added);
		return set;
	}

	// Each surface shader's programs' shaders, by its first; and its instance uniforms' names and sizes in floats, in their order in a record's
	// instance values.
	static final sets = new haxe.ds.ObjectMap<Shader, Array<Null<Shader>>>();
	static final instanceNames = new haxe.ds.ObjectMap<Shader, Array<String>>();
	static final instanceSizes = new haxe.ds.ObjectMap<Shader, Array<Int>>();

	// The first shader of each surface shader whose file has a vertex function.
	static final moving = new haxe.ds.ObjectMap<Shader, Bool>();

	// A surface shader's programs' shaders registered with its instance uniforms, and whether its file has a vertex function; returns the first, which stands for them.
	// Inserted by compileSurface.
	static function register(path:String, shaders:Array<Null<Shader>>, names:Array<String>, sizes:Array<Int>, moves:Bool):Shader {
		sets.set(shaders[0], shaders);
		if (moves)
			moving.set(shaders[0], true);
		paths.set(shaders[0], path);
		instanceNames.set(shaders[0], names);
		instanceSizes.set(shaders[0], sizes);
		return shaders[0];
	}

	// Whether a shader is a surface shader's, from compileSurface.
	static function isSurface(shader:Shader):Bool
		return sets.exists(shader);

	// Installs the surface shaders in an application's renderer and the models' pass, called by each createShader.
	static function install(application:Application):Void {
		ModelPass.surfaceProgram = (pass, material) -> program(pass, material, pass.hookKind);
		ModelPass.writeSurface = write;
		ModelPass.hasSurfaceProgram = (pass, material) -> hasProgram(material, pass.hookKind);
		ModelPass.readInstance = readInstance;
		ModelPass.surfaceCasters = drawCasters;
		ModelPass.castsBySurface = castsItself;
		ModelPass.movesVertices = material -> moving.exists(material.shaderHandle.resource);
		ModelPass.readsVolume = (pass, material) -> readsVolume(material, pass.hookKind);
		var renderer = application.renderer;
		if (renderer.installedSurfaces == null) {
			var surfaces = new SurfaceShaders(renderer, application);
			renderer.installedSurfaces = surfaces;
			application.resources.releaseListeners.push((handle, _) -> surfaces.release(handle.toInt()));
		}
	}

	// A material's surface shader's program of a kind (ModelPass's LIT or UNLIT plus SKINNED, or CASTER plus SKINNED), the lit ones
	// through the shadows while a light of the layer casts, one for one casting light, one for few and one for more, and with DECALED the ones with decals laid on them.
	static function program(pass:ModelPass, material:Material3d, kind:Int):Program {
		return pass.renderer.installedSurfaces.use(material.shaderHandle.toInt(), material.shaderHandle.resource, indexOf(kind));
	}

	// The index of a kind's program in a surface shader's set, by how many lights cast in the layer.
	static function indexOf(kind:Int):Int {
		var skinned = kind & ModelPass.SKINNED != 0;
		return
			kind & ModelPass.IN_VOLUME != 0 ? volumeIndex(kind) : kind & ModelPass.CASTER != 0 ? (skinned ? CASTER_SKINNED : CASTER) : kind & ModelPass.PROGRAM == ModelPass.LIT ? (kind & ModelPass.DECALED != 0 ? (skinned ? DECALED_SKINNED : DECALED) : ModelPass.shadows == ModelPass.ONE_SHADOW ? (skinned ? ONE_SHADOWED_SKINNED : ONE_SHADOWED) : ModelPass.shadows == ModelPass.FEW_SHADOWS ? (skinned ? FEW_SHADOWED_SKINNED : FEW_SHADOWED) : ModelPass.shadows == ModelPass.MANY_SHADOWS ? (skinned ? SHADOWED_SKINNED : SHADOWED) : (skinned ? LIT_SKINNED : LIT)) : (skinned ? UNLIT_SKINNED : UNLIT);
	}

	// The program of a kind that reads a light volume.
	static function volumeIndex(kind:Int):Int
		return (kind & ModelPass.DECALED != 0
			|| ModelPass.shadows == ModelPass.MANY_SHADOWS ? VOLUME_DECALED : ModelPass.shadows == ModelPass.ONE_SHADOW ? VOLUME_ONE : VOLUME_FEW)
			+ (kind & ModelPass.SKINNED != 0 ? 1 : 0);

	// Whether a material's surface shader has the program of a kind that reads a light volume.
	static function readsVolume(material:Material3d, kind:Int):Bool {
		var set = volumeSet(material.shaderHandle.resource);
		return set != null && set[volumeIndex(kind)] != null;
	}

	// Whether a material's surface shader has the program of a kind.
	static function hasProgram(material:Material3d, kind:Int):Bool
		return kind & ModelPass.IN_VOLUME != 0 ? readsVolume(material, kind) : sets.get(material.shaderHandle.resource)[indexOf(kind)] != null;

	// Whether a material's surface shader has casters of its own: one whose file moves a vertex or discards.
	static function castsItself(material:Material3d):Bool {
		var set = sets.get(material.shaderHandle.resource);
		return set != null && set[CASTER] != null;
	}

	// The seconds played, the file's textures and its uniforms written into a surface's program: each the material's of its name, or a
	// white texture and 0.
	static function write(pass:ModelPass, p:Program, material:Material3d):Void {
		var time = p.blockOf("gyreTime");
		time.setFloat(p.offsetOf("gyreTime"), seconds);
		var own = p.textureNames;
		if (own.length > 0)
			pass.useSurfaceTextures(pass.renderer.installedSurfaces.application);
		for (t in 0...own.length) {
			var handle:ResourceHandle<helix.services.images.ImageData> = ResourceHandle.none;
			if (material.shaderTextures != null)
				handle = material.shaderTextures.get(own[t]);
			p.textures[p.textureSlots[t]] = pass.map(handle, ResourceHandle.none);
		}
		var names = p.valueNames;
		if (names.length == 0)
			return;
		var shared = material.values;
		for (u in 0...names.length) {
			var i = shared != null ? shared.names.indexOf(names[u]) : -1;
			var place = p.valuePlaces[u];
			var bytes = place.bytes, at = place.offset;
			for (k in 0...p.valueSizes[u])
				bytes.setFloat(at + k * 4, i < 0 ? 0 : shared.floats[i * 4 + k]);
		}
	}

	// A part's instance values written into ModelPass.instanceFloats, in the order of its material's surface shader's instance
	// uniforms: each the model's value of its name, its skeleton's owner's (bindSkeleton), the material's, or 0; 0 past them.
	static function readInstance(material:Material3d, model:Null<Model3d>):Void {
		var out = ModelPass.instanceFloats;
		for (k in 0...4)
			out[k] = 0;
		var shader = material.shaderHandle.resource;
		var names = shader != null ? instanceNames.get(shader) : null;
		if (names == null || names.length == 0)
			return;
		var sizes = instanceSizes.get(shader);
		var own = model != null ? model.values : null;
		var owner:Null<SurfaceValues> = null;
		if (model != null && model.posing != null) {
			var followed = (cast model.posing : ModelSkeleton).owner;
			if (followed != null && !followed.model.disposed)
				owner = followed.model.values;
		}
		var shared = material.values;
		var at = 0;
		for (u in 0...names.length) {
			var name = names[u];
			var from = own, i = own != null ? own.names.indexOf(name) : -1;
			if (i < 0) {
				from = owner;
				i = owner != null ? owner.names.indexOf(name) : -1;
			}
			if (i < 0) {
				from = shared;
				i = shared != null ? shared.names.indexOf(name) : -1;
			}
			var size = sizes[u];
			if (i >= 0)
				for (k in 0...size)
					out[at + k] = from.floats[i * 4 + k];
			at += size;
		}
	}

	// A run of one mesh whose material has a surface shader drawn into a shadow map's layer through the shader's caster, static or
	// skinned: the material's values and the seconds played written, the instances' values in their records, and its texture bound, so
	// a discard cuts the shadow. The run is the passes' (runLead and the others).
	static function drawCasters(passes:ShadowPasses, pass:ModelPass):Void {
		var lead = passes.runLead;
		var copy = passes.copies[lead], material = passes.surfaces[lead];
		var skinned = passes.bones[lead] >= 0;
		var p = program(pass, material, ModelPass.CASTER + (skinned ? ModelPass.SKINNED : 0));
		var table = p.pipelines;
		if (table[0] == 0)
			table[0] = pass.createPipeline(p, true, ModelPass.OPAQUE, false, skinned, true);
		pass.writeViewProjection(p, passes.runMatrix);
		pass.writeColor(p, material.color);
		ModelPass.writeVector(p, "surfaceMaterial", material.metallic, material.roughness, 0);
		var camera = CameraView.world;
		ModelPass.writeVector(p, "cameraPosition", camera.m12, camera.m13, camera.m14);
		write(pass, p, material);
		p.blockOf("gyreShadowPass").setFloat(p.offsetOf("gyreShadowPass"), 1);
		var bound = p.textures;
		if (p.surfaceSlot >= 0)
			bound[p.surfaceSlot] = pass.resolve(material, passes.runApplication);
		var buffers = passes.drawBuffers, offsets = passes.offsets;
		if (skinned) {
			bound[p.paletteSlot] = pass.paletteTexture;
			buffers = passes.skinBuffers;
			offsets = passes.skinOffsets;
			buffers[2] = copy.skinBuffer;
		}
		buffers[0] = copy.vertexBuffer;
		buffers[1] = pass.buffer;
		offsets[1] = passes.runOffset;
		passes.graphics.draw(table[0], buffers, offsets, copy.indexBuffer, 0, copy.indexCount, passes.runFirst, passes.runInstances, bound, p.samplings,
			p.uniforms);
		Performance.countShadowDraw(copy.indexCount, passes.runInstances);
	}

	// The seconds played, read at each frame's start.
	static var seconds = 0.;

	final renderer:Renderer;
	final application:Application;
	// Each surface shader's programs, by its resource's handle: null until each one's first draw.
	final copies = new Map<Int, Array<Null<Program>>>();
	// The function each shader calls after its replacement in place, by the shader, added with its first program.
	final listeners = new haxe.ds.ObjectMap<Shader, Shader->Void>();
	#if helix_asset_directory
	// The watches of the programs' files, which replace them in place.
	final shaders:helix.services.shaders.Shaders;
	#end

	function new(renderer:Renderer, application:Application) {
		this.renderer = renderer;
		this.application = application;
		renderer.starts.push(startFrame);
		#if helix_asset_directory
		shaders = new helix.services.shaders.Shaders(application.useAssets());
		#end
	}

	// The frame's start: the programs whose files changed replaced, and the seconds played read.
	function startFrame():Void {
		#if helix_asset_directory
		shaders.prepareFrame();
		#end
		seconds = application.playClock.seconds;
	}

	// A surface shader's program, created at its first draw: its textures' slots and their samplings, its pipelines' table, and the
	// places of the file's uniforms.
	function use(handle:Int, shader:Shader, index:Int):Program {
		var programs = copies.get(handle);
		if (programs == null) {
			programs = [for (_ in 0...PROGRAMS) null];
			copies.set(handle, programs);
		}
		var p = programs[index];
		if (p != null)
			return p;
		var compiled = sets.get(shader)[index];
		watch(compiled);
		p = programs[index] = new Program(renderer.graphics, compiled);
		var s = p.shader;
		p.findSlots();
		var names = [], places = [], sizes = [];
		for (u in s.uniforms)
			if (u.blockName == "helix_uniforms" && OWN.indexOf(u.name) < 0 && !StringTools.startsWith(u.name, "helix_")) {
				names.push(u.name);
				places.push(p.placeOf(u.name));
				var type:String = u.type;
				sizes.push(type == "vec4" ? 4 : type == "vec3" ? 3 : 1);
			}
		p.textureNames = [for (t in s.samplers) if (TEXTURES.indexOf(t.name) < 0) t.name];
		p.textureSlots = [for (t in s.samplers) if (TEXTURES.indexOf(t.name) < 0) t.slot];
		p.valueNames = names;
		p.valuePlaces = places;
		p.valueSizes = sizes;
		return p;
	}

	// Gyre's own uniforms, which a draw writes itself. Every other loose uniform is the file's, but those the compiler and the
	// platform's adapters write, whose names begin with helix_.
	static final OWN = [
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

	// Gyre's own textures. Every other is the file's.
	static final TEXTURES = [
		"surfaceTexture",
		"surfaceMetallicRoughness",
		"surfaceNormal",
		"surfaceOcclusion",
		"surfaceEmission",
		"bonePalette",
		"lightTable",
		"lightVolume",
		"shadowMap",
		"gyreDecalPictures"
	];

	// A program's shader's replacement in place listened for, once: the program disposed in every copy, created again at its next draw.
	// In a development build, its file is watched.
	function watch(shader:Shader):Void {
		if (listeners.exists(shader))
			return;
		var listener = (replaced:Shader) -> replace(replaced);
		listeners.set(shader, listener);
		shader.reloadListeners.push(listener);
		#if helix_asset_directory
		shaders.watch(shader);
		#end
	}

	// A replaced shader's programs disposed with their pipelines.
	function replace(shader:Shader):Void
		for (programs in copies)
			for (i in 0...PROGRAMS) {
				var p = programs[i];
				if (p != null && p.shader == shader) {
					dispose(p);
					programs[i] = null;
				}
			}

	// A released surface shader's programs disposed with their pipelines.
	function release(handle:Int):Void {
		var programs = copies.get(handle);
		if (programs == null)
			return;
		copies.remove(handle);
		for (p in programs)
			if (p != null)
				dispose(p);
	}

	// A program disposed with its pipelines.
	function dispose(p:Program):Void {
		for (pipeline in p.pipelines)
			if (pipeline != 0)
				renderer.graphics.disposePipeline(pipeline);
		p.dispose();
	}
}
