package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.platform.IGraphics;
import helix.services.shaders.Shader;

/** A program of Gyre's renderer on the GPU: its compiled shader, the bytes of its uniform blocks, and its pipelines by state. Cribbed
	from helix-raylib's `Program`, without raylib's locations, values and twins. */
@:noCompletion
@:allow(helix.gyre)
class Program {
	// The compiled shader.
	final shader:Shader;
	final graphics:IGraphics;
	// The platform's program, created again after a lost context by the platform under the same handle.
	final handle:Int;
	// The bytes of each uniform block, by its index in a draw's uniforms: the vertex stage's slot n at n, the fragment stage's at 4 + n,
	// a block both stages read at both.
	final uniforms:Array<Null<Bytes>> = [for (_ in 0...8) null];
	// The pipelines created, by the state each draws with.
	final pipelines = new Map<Int, Int>();
	// The slots of a surface's samplers, set as its program is created (ModelPass): its texture's, a skinned surface's bone palette's,
	// and a shadowed surface's shadow map's (-1 for a program without shadows). The frame whose shadows were last written into its
	// uniforms (ShadowPasses).
	var surfaceSlot = 0;
	var paletteSlot = 0;
	var shadowSlot = -1;
	var shadowStamp = 0;
	// A shadowed program's textures and their samplings, by slot, which its draws bind (ShadowPasses); null for the others, whose draws
	// bind the models' pass's. Without initial values, as only the shadows set them.
	var textures:Null<Array<Int>>;
	var samplings:Null<Array<helix.platform.Sampling>>;
	// The frame whose hemisphere lights' sum was last written into its uniforms (SceneLights).
	var hemisphereFrame = 0;

	function new(graphics:IGraphics, shader:Shader) {
		this.graphics = graphics;
		this.shader = shader;
		handle = graphics.createShader(shader.source);
		for (block in shader.source.uniformBlocks) {
			var bytes = Bytes.alloc(block.size);
			bytes.fill(0, block.size, 0);
			if (block.stage != "fragment")
				uniforms[block.slot] = bytes;
			if (block.stage != "vertex")
				uniforms[4 + block.slot] = bytes;
		}
	}

	// The pipeline drawing in a state, created by create on its first use.
	function pipeline(state:Int, create:Int->Int):Int {
		var found = pipelines.get(state);
		if (found != null)
			return found;
		var created = create(handle);
		pipelines.set(state, created);
		return created;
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
		var found = new UniformPlace(bytes != null ? bytes : uniforms[4 + place.blockSlot], place.offset);
		places.set(name, found);
		return found;
	}

	// The pipelines and the program disposed.
	function dispose():Void {
		for (p in pipelines)
			graphics.disposePipeline(p);
		pipelines.clear();
		graphics.disposeShader(handle);
	}
}

/** A uniform's place in a program: the bytes of its block and its offset there. */
@:noCompletion
@:allow(helix.gyre)
class UniformPlace {
	final bytes:Bytes;
	final offset:Int;

	function new(bytes:Bytes, offset:Int) {
		this.bytes = bytes;
		this.offset = offset;
	}
}
