package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.Performance;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** A program that draws images over the whole view of a pass, with scene_image.vert for its vertex stage. */
@:noCompletion
@:allow(helix.gyre)
class ImageDraw {
	static final SAMPLING = new Sampling(Linear, Clamp, Clamp);

	final graphics:IGraphics;
	// The program and its pipeline. A lost context creates them again under their handles.
	final program:Program;
	final pipeline:Int;
	// The draw's buffer, the triangle's corners, 0 until the first draw and after a lost context; and its textures, by slot.
	final buffers = [0];
	final textures:Array<Int>;
	final samplings:Array<Sampling>;

	function new(renderer:Renderer, shader:Shader, ?blend:Blend) {
		graphics = renderer.graphics;
		program = new Program(graphics, shader);
		textures = [for (_ in shader.samplers) 0];
		samplings = [for (_ in shader.samplers) SAMPLING];
		pipeline = graphics.createPipeline({
			shader: program.handle,
			buffers: [
				{
					stride: 8,
					instanced: false,
					attributes: [
						{slot: program.shader.getAttribute("vertexPosition").slot, format: Float2, offset: 0}
					]
				}
			],
			primitive: Triangles,
			indexed: false,
			blend: blend == null ? Blend.OPAQUE : blend,
			colorWrite: All,
			depthTest: Always,
			depthWrite: false,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: ClipScale,
			flipBlockSlot: program.placeOf("clipScale").blockSlot,
			flipOffset: program.placeOf("clipScale").offset
		});
		renderer.restores.push(() -> buffers[0] = 0);
	}

	// Draws over a pass of a size.
	function draw(width:Int, height:Int):Void
		drawAt(0, 0, width, height);

	// Draws over a rectangle of a pass, in its pixels from the bottom left.
	function drawAt(x:Int, y:Int, width:Int, height:Int):Void {
		if (buffers[0] == 0) {
			// The triangle's corners in clip space: the bottom left, past the right and past the top, covering the view.
			var corners = Bytes.alloc(24);
			corners.setFloat(0, -1);
			corners.setFloat(4, -1);
			corners.setFloat(8, 3);
			corners.setFloat(12, -1);
			corners.setFloat(16, -1);
			corners.setFloat(20, 3);
			buffers[0] = graphics.createStaticBuffer(corners, 24, false);
		}
		graphics.applyViewport(x, y, width, height);
		graphics.draw(pipeline, buffers, null, 0, 0, 3, 0, 1, textures, samplings, program.uniforms);
		Performance.countDraw(3, 1);
	}
}
