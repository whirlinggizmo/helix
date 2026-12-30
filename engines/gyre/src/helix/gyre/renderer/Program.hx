package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.platform.IGraphics;
import helix.services.shaders.Shader;

/** A program of Gyre's renderer on the GPU: its compiled shader and the bytes of its uniform blocks. Each pass retains its own pipelines. Cribbed
	from helix-raylib's `Program`, without raylib's locations, values and twins. */
@:noCompletion
@:allow(helix.gyre)
class Program {
	// The programs created while a scene's shaders are compiled (SceneShaders), or null.
	static var ahead:Null<Array<Program>> = null;
	#if debug
	// Whether the played scene's shaders were compiled, so a program created since is reported.
	static var compiled = false;
	#end

	// The compiled shader.
	final shader:Shader;
	final graphics:IGraphics;
	// The platform's program, created again after a lost context by the platform under the same handle.
	final handle:Int;
	// The bytes of each uniform block, by its index in a draw's uniforms: the vertex stage's slot n at n, the fragment stage's at 4 + n,
	// a block both stages read at both.
	final uniforms:Array<Null<Bytes>> = [for (_ in 0...8) null];
	// The slots of a surface's samplers, set as its program is created (ModelPass): its texture's, a skinned surface's bone palette's,
	// and a shadowed surface's shadow map's (-1 for a program without shadows).
	var surfaceSlot = 0;
	var paletteSlot = 0;
	var shadowSlot = -1;
	// The slots of a lit material's other textures (maps.glsl), -1 for a program that doesn't sample them.
	var metallicRoughnessSlot = -1;
	var normalSlot = -1;
	var occlusionSlot = -1;
	var emissionSlot = -1;
	// The slot of the decals' pictures (decals.glsl), -1 for a program without decals.
	var decalSlot = -1;
	// A lit, a skinned or a surface shader's program's textures and their samplings, by slot, which its draws bind (findSlots); null for the others, whose draws
	// bind the models' pass's. Without initial values, as findSlots sets them.
	var textures:Null<Array<Int>>;
	var samplings:Null<Array<helix.platform.Sampling>>;
	// The slot of a lit program's light table (lights.glsl), -1 for an unlit one, and the walk whose lights were last written into its
	// uniforms (SceneLights), 0 once the default sun was.
	var lightSlot = -1;
	// The slot of the light volume's cells of a lit program drawn in one (lights.glsl), -1 for the others, and the texture of the volume last
	// written into its uniforms (LightVolumes).
	var volumeSlot = -1;
	var volumeTexture = 0;
	// The casters' rows a program of few shadows reads (shadows.glsl), or null.
	var castersPlace:Null<UniformPlace> = null;
	var lightFrame = 0;
	// A surface shader's program's or a mapped one's own pipelines, by state (ModelPass's OPAQUE, ALPHA or ADD, plus 3 for a mirrored part; a caster's at
	// 0), and the places of the file's uniforms with their names and their floats (1, 3 or 4), which a draw writes from a material's
	// values (SurfaceShaders). Without initial values, as only the surface shaders set them.
	var pipelines:Null<Array<Int>>;
	var valueNames:Null<Array<String>>;
	var valuePlaces:Null<Array<UniformPlace>>;
	var valueSizes:Null<Array<Int>>;
	// A surface shader's program's textures of the file's own: their names, and their slots.
	var textureNames:Null<Array<String>>;
	var textureSlots:Null<Array<Int>>;

	function new(graphics:IGraphics, shader:Shader) {
		this.graphics = graphics;
		this.shader = shader;
		handle = graphics.createShader(shader.source);
		if (ahead != null)
			ahead.push(this);
		#if debug
		else if (compiled)
			helix.log.Log.warn('a shader${shader.filePath == null ? "" : " (" + shader.filePath + ")"} was compiled as it was first drawn with, after Scene.compileShaders: add what it is drawn for to the scene before the call, hidden',
				"gyre");
		#end
		for (block in shader.source.uniformBlocks) {
			var bytes = Bytes.alloc(block.size);
			bytes.fill(0, block.size, 0);
			if (block.stage != "fragment")
				uniforms[block.slot] = bytes;
			if (block.stage != "vertex")
				uniforms[4 + block.slot] = bytes;
		}
	}

	// Its samplers' slots found (-1 for one it doesn't have), and its own textures, their samplings and its pipelines' table created: a
	// surface shader's program, a lit one or a skinned one.
	function findSlots():Void {
		surfaceSlot = slotOf("surfaceTexture");
		paletteSlot = slotOf("bonePalette");
		shadowSlot = slotOf("shadowMap");
		lightSlot = slotOf("lightTable");
		volumeSlot = slotOf("lightVolume");
		metallicRoughnessSlot = slotOf("surfaceMetallicRoughness");
		normalSlot = slotOf("surfaceNormal");
		occlusionSlot = slotOf("surfaceOcclusion");
		emissionSlot = slotOf("surfaceEmission");
		decalSlot = slotOf("gyreDecalPictures");
		if (shader.findUniform("gyreCasters") != null)
			castersPlace = placeOf("gyreCasters");
		textures = [for (_ in shader.samplers) 0];
		samplings = [for (_ in shader.samplers) ModelPass.SURFACE];
		if (volumeSlot >= 0)
			samplings[volumeSlot] = new helix.platform.Sampling(Linear, Clamp, Clamp, Nearest);
		if (decalSlot >= 0)
			samplings[decalSlot] = new helix.platform.Sampling(Linear, Clamp, Clamp, Linear);
		pipelines = [for (_ in 0...6) 0];
	}

	function slotOf(name:String):Int {
		var sampler = shader.findSampler(name);
		return sampler == null ? -1 : sampler.slot;
	}

	// Each uniform's place, by its name, read from the shader at its first use, so a draw that writes it doesn't allocate.
	final places = new Map<String, UniformPlace>();

	// The bytes of the block containing a uniform, which a draw's uniforms submit.
	function blockOf(name:String):Bytes
		return placeOf(name).bytes;

	// The byte offset of a uniform in its block (blockOf).
	function offsetOf(name:String):Int
		return placeOf(name).offset;

	// A uniform's place: its block's bytes and its offset there, read from the shader at its first use.
	function placeOf(name:String):UniformPlace {
		var known = places.get(name);
		if (known != null)
			return known;
		var place = shader.findUniformPlace(shader.getUniform(name));
		var bytes = uniforms[place.blockSlot];
		var found = new UniformPlace(bytes != null ? bytes : uniforms[4 + place.blockSlot], place.blockSlot, place.offset);
		places.set(name, found);
		return found;
	}

	// The program disposed. The pipelines created with it are disposed by the pass that retains them.
	function dispose():Void
		graphics.disposeShader(handle);
}

/** A uniform's place in a program: the bytes of its block, the block's slot and its offset there. */
@:noCompletion
@:allow(helix.gyre)
class UniformPlace {
	final bytes:Bytes;
	final blockSlot:Int;
	final offset:Int;

	function new(bytes:Bytes, blockSlot:Int, offset:Int) {
		this.bytes = bytes;
		this.blockSlot = blockSlot;
		this.offset = offset;
	}
}
