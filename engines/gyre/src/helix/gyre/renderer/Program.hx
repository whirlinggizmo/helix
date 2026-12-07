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

	// The bytes of the block containing a uniform, which a draw's uniforms submit.
	function blockOf(name:String):Bytes {
		var place = shader.findUniformPlace(shader.getUniform(name));
		var bytes = uniforms[place.blockSlot];
		return bytes != null ? bytes : uniforms[4 + place.blockSlot];
	}

	// The byte offset of a uniform in its block (blockOf).
	function offsetOf(name:String):Int
		return shader.findUniformPlace(shader.getUniform(name)).offset;

	// The pipelines and the program disposed.
	function dispose():Void {
		for (p in pipelines)
			graphics.disposePipeline(p);
		pipelines.clear();
		graphics.disposeShader(handle);
	}
}
