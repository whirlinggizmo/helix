package helix.gyre.renderer;

import helix.platform.IGraphics;
import helix.services.shaders.Shader;

/** The images a scene's layers are drawn into before the screen's pass, at the resolution and with the samples the application's
	`GraphicsSettings` state, and their draw over the screen.

	The layers up to the last 3D one are drawn into an image at the resolution's scale. The 2D layers after it are drawn at the window's
	size: over that image into another when they are drawn with several samples, or in the screen's pass. At a scale of 1, every layer is
	drawn into an image of the window's size, and with one sample too, in the screen's pass without an image. An image ends at a layer
	with effects (`SceneEffects`) or an outlined model (`Outlines`), which are drawn with the image, over the next one or the screen.

	Installed by the first setting that requires an image (`GraphicsSettings`) and by the first layer with effects or an outlined model, so an application
	without them doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class SceneImages {
	// The effects' hooks, set by the first (SceneEffects.install): whether a layer has any this frame, what is drawn from a layer's
	// finished image before its effects, and an image drawn with them. Without initial values, as Renderer.drawUi.
	static var hasEffects:Null<(layer:SceneLayer) -> Bool>;
	static var prepareEffects:Null<(renderer:Renderer, layer:SceneLayer) -> Void>;
	static var drawEffects:Null<(renderer:Renderer, layer:SceneLayer) -> Void>;
	// The image passed to both, as hxcpp boxes an integer past 255 passed through a function value.
	static var hookTarget = 0;

	// The outlines' hooks, set by the first (Outlines.change): whether a layer has any this frame, their masks drawn once its image is, and their
	// lines drawn over the image. Without initial values, as hasEffects.
	static var hasOutlines:Null<(layer:SceneLayer) -> Bool>;
	static var prepareOutlines:Null<(renderer:Renderer, layer:SceneLayer) -> Void>;
	static var drawOutlines:Null<(renderer:Renderer) -> Void>;

	final renderer:Renderer;
	final graphics:IGraphics;
	final settings:GraphicsSettings;
	// The frame's images, in the order they are drawn: each one's render target, its size, and how many this frame has.
	final targets:Array<Int> = [];
	final widths:Array<Int> = [];
	final heights:Array<Int> = [];
	var used = 0;
	// Whether a setting changed since the last frame, by which the images are created again.
	var changed = false;
	// The image that covers the screen this frame, or 0, and the layer whose effects it is drawn with, or null.
	var shown = 0;
	var shownLayer:Null<SceneLayer> = null;
	// Whether the outlines of its last layer are drawn over it.
	var shownOutlined = false;
	final image:ImageDraw;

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
		image = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/scene_image.frag"));
		renderer.restores.push(() -> changed = true);
	}

	// The scene's layers drawn into their images, before the screen's pass. The renderer's screenLayer is the first left for it.
	function drawLayers(scene:Scene):Void {
		if (changed) {
			changed = false;
			for (i in 0...targets.length)
				dispose(i);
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
		shownLayer = null;
		shownOutlined = false;
		used = 0;
		var next = 0;
		if (settings.resolutionScale != 1) {
			next = drawEffected(scene, next, scaled, settings.resolutionScale);
			if (next < scaled) {
				draw(scene, next, scaled, settings.resolutionScale, null, false);
				next = scaled;
			}
		}
		next = drawEffected(scene, next, visible, 1);
		if (settings.msaaSampleCount > 1 && next < visible) {
			draw(scene, next, visible, 1, null, false);
			next = visible;
		}
		renderer.screenLayer = next;
	}

	// The layers of a scene from one up to the last with effects before another drawn, an image for each with effects; returns the first
	// layer left.
	function drawEffected(scene:Scene, from:Int, to:Int, scale:Float):Int {
		var next = from;
		if (hasEffects == null && hasOutlines == null)
			return next;
		for (i in from...to) {
			var layer = scene.sceneLayers[i];
			if (!layer.visible)
				continue;
			var effected = hasEffects != null && hasEffects(layer),
				outlined = hasOutlines != null && hasOutlines(layer);
			if (effected || outlined) {
				draw(scene, next, i + 1, scale, effected ? layer : null, outlined);
				next = i + 1;
			}
		}
		return next;
	}

	// The layers of a scene from one to another (excluded) drawn into an image at a scale of the window, over the image shown so far or
	// the scene's background. The image is then the one shown, with the effects of a layer, or without any (null).
	function draw(scene:Scene, from:Int, to:Int, scale:Float, effected:Null<SceneLayer>, outlined:Bool):Void {
		var width = Math.round(renderer.frameWidth * scale),
			height = Math.round(renderer.frameHeight * scale);
		width = width > 0 ? width : 1;
		height = height > 0 ? height : 1;
		var i = used++;
		if (i == targets.length) {
			targets.push(0);
			widths.push(0);
			heights.push(0);
		}
		if (widths[i] != width || heights[i] != height)
			dispose(i);
		if (targets[i] == 0) {
			targets[i] = graphics.createRenderTarget(width, height, Rgba8, Buffer, settings.msaaSampleCount);
			widths[i] = width;
			heights[i] = height;
		}
		var color = scene.background;
		graphics.beginTargetPass(targets[i], ((color >> 16) & 0xff) / 255, ((color >> 8) & 0xff) / 255, (color & 0xff) / 255, 1);
		renderer.passWidth = width;
		renderer.passHeight = height;
		drawImage();
		renderer.drawSceneLayers(scene, from, to);
		graphics.endTargetPass();
		shown = targets[i];
		shownLayer = effected;
		if (effected != null) {
			hookTarget = shown;
			prepareEffects(renderer, effected);
		}
		shownOutlined = outlined;
		if (outlined)
			prepareOutlines(renderer, scene.sceneLayers[to - 1]);
		renderer.passWidth = renderer.frameWidth;
		renderer.passHeight = renderer.frameHeight;
	}

	// The image shown so far drawn over the pass, first in it, with its layer's effects.
	function drawImage():Void {
		if (shown == 0)
			return;
		if (shownLayer != null) {
			hookTarget = shown;
			drawEffects(renderer, shownLayer);
		} else {
			image.textures[0] = shown;
			image.draw(renderer.passWidth, renderer.passHeight);
		}
		if (shownOutlined)
			drawOutlines(renderer);
	}

	function dispose(image:Int):Void
		if (targets[image] != 0) {
			graphics.disposeTexture(targets[image]);
			targets[image] = 0;
		}
}
