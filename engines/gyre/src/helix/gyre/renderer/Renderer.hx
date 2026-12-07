package helix.gyre.renderer;

import helix.platform.IGraphics;

/** Gyre's renderer: a frame drawn on helix-platform's `IGraphics`, cleared to the scene's background, then the scene's UI over it.

	The application constructs it, and its parts are installed by use: the GPU copies of the images by the first image drawn, the quad
	batch by the first quad, and the UI's pass by the first UI node that draws (`UiPass.install`), so an application without one doesn't
	link the layout pass or the quad batch. */
@:noCompletion
@:allow(helix.gyre)
class Renderer {
	// The UI's pass, set by the first UI node that draws. Without an initial value, as hxcpp resets a static's initial value after the
	// __init__s.
	static var drawUi:Null<(renderer:Renderer, scene:Scene) -> Void>;

	final graphics:IGraphics;
	final resources:Resources;
	// The frame's size, in framebuffer pixels.
	var frameWidth = 1;
	var frameHeight = 1;
	var installedImages:Null<GpuImages> = null;
	var installedQuads:Null<QuadBatch> = null;
	// What each part installed creates again after a lost context, in the order the parts were installed: a hook each part adds, so
	// the frame doesn't name a part.
	final restores:Array<Void->Void> = [];

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		this.resources = resources;
	}

	// Draws a frame: the view cleared to the background, then the scene's UI when a scene is entered, then the frame ended and presented.
	function drawFrame(scene:Null<Scene>, background:Int, width:Int, height:Int):Void {
		frameWidth = width;
		frameHeight = height;
		graphics.beginFrame(width, height, background);
		if (scene != null && drawUi != null)
			drawUi(this, scene);
		graphics.endFrame();
		graphics.present();
	}

	// The GPU copies of the images, installed by the first image drawn.
	function useImages():GpuImages {
		if (installedImages == null) {
			var images = new GpuImages(graphics, resources);
			restores.push(images.restored);
			installedImages = images;
		}
		return installedImages;
	}

	// The quad batch, installed by the first quad.
	function useQuads():QuadBatch {
		if (installedQuads == null) {
			var quads = new QuadBatch(graphics);
			restores.push(quads.restored);
			installedQuads = quads;
		}
		return installedQuads;
	}

	// After a lost context (`GraphicsRestored`): every texture and static buffer is created again at its next use.
	function restored():Void
		for (restore in restores)
			restore();
}
