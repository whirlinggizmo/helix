package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.Performance;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** The images a scene's layers are drawn into before the screen's pass, at the resolution and with the samples the application's
	`GraphicsSettings` state, and their draw over the screen.

	The layers up to the last 3D one are drawn into the first image, at the resolution's scale. The 2D layers after it are drawn at the
	window's size: over the first image into the second when they are drawn with several samples, or in the screen's pass. At a scale of 1,
	every layer is drawn into the second image, and with one sample too, in the screen's pass without an image.

	Installed by the first setting that requires an image (`GraphicsSettings`), so an application without one doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class SceneImages {
	// The images: the scaled one, and the one at the window's size.
	static inline final SCALED = 0;
	static inline final WHOLE = 1;
	static final SAMPLING = new Sampling(Linear, Clamp, Clamp);

	final renderer:Renderer;
	final graphics:IGraphics;
	final settings:GraphicsSettings;
	// Each image's render target, 0 until it is drawn into, and its size.
	final targets = [0, 0];
	final widths = [0, 0];
	final heights = [0, 0];
	// Whether a setting changed since the last frame, by which the images are created again.
	var changed = false;
	// The image that covers the screen this frame, or 0.
	var shown = 0;
	// The program and its pipeline that draw an image. A lost context creates them again under their handles.
	final program:Program;
	final pipeline:Int;
	// The draw's buffer, the triangle's corners, 0 until the first draw and after a lost context; and its texture and sampling.
	final buffers = [0];
	final textures = [0];
	final samplings:Array<Sampling> = [SAMPLING];

	// Installs the images in a renderer, or marks them changed.
	static function apply(renderer:Renderer, settings:GraphicsSettings):Void {
		if (renderer.drawLayers == null) {
			var images = new SceneImages(renderer, settings);
			renderer.drawLayers = images.drawLayers;
			renderer.drawImage = images.drawImage;
			renderer.changeImages = () -> images.changed = true;
		}
		renderer.changeImages();
	}

	function new(renderer:Renderer, settings:GraphicsSettings) {
		this.renderer = renderer;
		this.settings = settings;
		graphics = renderer.graphics;
		program = new Program(graphics, Shader.compile("shaders/scene_image.vert", "shaders/scene_image.frag"));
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
		renderer.restores.push(() -> {
			buffers[0] = 0;
			changed = true;
		});
	}

	// The scene's layers drawn into their images, before the screen's pass. The renderer's screenLayer is the first left for it.
	function drawLayers(scene:Scene):Void {
		if (changed) {
			changed = false;
			dispose(SCALED);
			dispose(WHOLE);
		}
		var layers = scene.sceneLayers;
		// The layers up to the last visible 3D one, and up to the last visible one.
		var scaled = 0, visible = 0;
		for (i in 0...layers.length)
			if (layers[i].visible) {
				visible = i + 1;
				if (layers[i].drawnScaled())
					scaled = i + 1;
			}
		shown = 0;
		var next = 0;
		if (settings.resolutionScale != 1 && scaled > 0) {
			shown = draw(SCALED, scene, 0, scaled, settings.resolutionScale);
			next = scaled;
		}
		if (settings.msaaSampleCount > 1 && next < visible) {
			shown = draw(WHOLE, scene, next, visible, 1);
			next = visible;
		}
		renderer.screenLayer = next;
	}

	// The layers of a scene from one to another (excluded) drawn into an image at a scale of the window, over the image shown so far or
	// the scene's background; returns its render target.
	function draw(image:Int, scene:Scene, from:Int, to:Int, scale:Float):Int {
		var width = Math.round(renderer.frameWidth * scale),
			height = Math.round(renderer.frameHeight * scale);
		width = width > 0 ? width : 1;
		height = height > 0 ? height : 1;
		if (widths[image] != width || heights[image] != height)
			dispose(image);
		if (targets[image] == 0) {
			targets[image] = graphics.createRenderTarget(width, height, Rgba8, Buffer, settings.msaaSampleCount);
			widths[image] = width;
			heights[image] = height;
		}
		var color = scene.background;
		graphics.beginTargetPass(targets[image], ((color >> 16) & 0xff) / 255, ((color >> 8) & 0xff) / 255, (color & 0xff) / 255, 1);
		renderer.passWidth = width;
		renderer.passHeight = height;
		if (shown != 0)
			drawTexture(shown);
		renderer.drawSceneLayers(scene, from, to);
		graphics.endTargetPass();
		renderer.passWidth = renderer.frameWidth;
		renderer.passHeight = renderer.frameHeight;
		return targets[image];
	}

	// The image drawn over the screen, first in its pass.
	function drawImage():Void
		if (shown != 0)
			drawTexture(shown);

	// A render target's texture drawn over the whole of the pass's view.
	function drawTexture(texture:Int):Void {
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
		textures[0] = texture;
		graphics.applyViewport(0, 0, renderer.passWidth, renderer.passHeight);
		graphics.draw(pipeline, buffers, null, 0, 0, 3, 0, 1, textures, samplings, program.uniforms);
		Performance.countDraw(3, 1);
	}

	function dispose(image:Int):Void
		if (targets[image] != 0) {
			graphics.disposeTexture(targets[image]);
			targets[image] = 0;
		}
}
