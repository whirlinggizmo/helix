package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.platform.Blend;
import helix.services.shaders.Shader;

/** The depth's clear between two layers, in the screen's pass: one triangle over the framebuffer at the far plane, through
	`depth_clear.vert` and `depth_clear.frag`, depth tested `Always` and written, its colors masked, so the depth is the farthest and the
	colors are retained.

	Installed by the first layer drawn after another (`SceneWalk`), so an application of one layer doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class DepthClear {
	final renderer:Renderer;
	final graphics:helix.platform.IGraphics;
	// The program and its pipeline, created with the clear. A lost context creates them again under their handles.
	final program:Program;
	final pipeline:Int;
	// The draw's buffer, the triangle's corners, 0 until the first draw and after a lost context; and its textures and samplings,
	// empty.
	final buffers = [0];
	final textures:Array<Int> = [];
	final samplings:Array<helix.platform.Sampling> = [];

	function new(renderer:Renderer) {
		this.renderer = renderer;
		graphics = renderer.graphics;
		program = new Program(graphics, Shader.compile("shaders/depth_clear.vert", "shaders/depth_clear.frag"));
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
			blend: Blend.OPAQUE,
			colorWrite: None,
			depthTest: Always,
			depthWrite: true,
			cull: None,
			clockwise: false,
			depthOnly: false,
			flip: None
		});
		renderer.restores.push(restored);
	}

	// The depth cleared over the framebuffer.
	function draw():Void {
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
		graphics.applyViewport(0, 0, renderer.frameWidth, renderer.frameHeight);
		graphics.draw(pipeline, buffers, null, 0, 0, 3, 0, 1, textures, samplings, program.uniforms);
		Performance.countDraw(3, 1);
	}

	// After a lost context: the corners' buffer created again at the next draw.
	function restored():Void
		buffers[0] = 0;
}
