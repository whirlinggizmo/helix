package helix.gyre.renderer;

import helix.platform.IGraphics;
import helix.platform.TextureFormat;
import helix.services.shaders.Shader;

/** The 3D layers' bloom and grading (`SceneLayer3d.bloomStrength`, `SceneLayer3d.contrast` and the rest), drawn with a layer's image (`SceneImages`).

	What glows is read from the image, its colors and how far past white each was (output.glsl), into the first of a chain of smaller
	images, each half the last. Back up the chain, each is mixed with the one after it, spread, by the bloom's radius. The first is LARGEST
	pixels high in every window, so a radius is a share of the view and not of its pixels. The glow and the grading are drawn with the image,
	over the next image or the screen.

	Installed by the first effect set, so an application without one doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class SceneEffects {
	// The heights of the chain's images: the largest, and how many halve it.
	static inline final LARGEST = 256;
	static inline final LEVELS = 6;
	// The share of the wider image mixed in at a radius of 1. With the whole of it, the glow would be the smallest image alone.
	static inline final WIDEST = .9;

	static var installed:Null<SceneEffects> = null;

	final renderer:Renderer;
	final graphics:IGraphics;
	// The chain on its way down, and on its way up without the smallest, 0 until drawn into, and the width they were created at.
	final shrunk = [for (_ in 0...LEVELS) 0];
	final grown = [for (_ in 0...LEVELS - 1) 0];
	var width = 0;
	final format:TextureFormat;
	// The passes: what glows read, an image halved, one mixed with the next, and the image drawn with its effects. The first three are
	// created by the first bloom.
	var extract:Null<ImageDraw> = null;
	var shrink:Null<ImageDraw> = null;
	var grow:Null<ImageDraw> = null;
	final show:ImageDraw;

	static function install():Void {
		if (Renderer.useEffects != null)
			return;
		Renderer.useEffects = use;
		SceneImages.hasEffects = hasEffects;
		SceneImages.prepareEffects = (renderer, layer) -> installed.prepare(SceneImages.hookTarget, layer);
		SceneImages.drawEffects = (renderer, layer) -> installed.draw(SceneImages.hookTarget, layer);
	}

	// Before a frame's images: whether each layer glows, and the images and the effects created at the first layer with any.
	static function use(renderer:Renderer, scene:Scene):Void {
		var application = scene.owner, any = false;
		for (layer in scene.sceneLayers) {
			var effects = layer.effects;
			if (effects == null)
				continue;
			effects.glows = effects.bloomStrength > 0 && application.graphicsSettings.bloomEnabled;
			any = any || effects.glows || effects.grades();
		}
		if (!any)
			return;
		if (renderer.drawLayers == null)
			SceneImages.apply(renderer, application.graphicsSettings);
		if (installed == null || installed.renderer != renderer)
			installed = new SceneEffects(renderer);
	}

	static function hasEffects(layer:SceneLayer):Bool
		return layer.effects != null && (layer.effects.glows || layer.effects.grades());

	function new(renderer:Renderer) {
		this.renderer = renderer;
		graphics = renderer.graphics;
		// Without float images a glow is at most white, so a bright light's is fainter.
		format = graphics.canRender(Rgba16f) ? Rgba16f : Rgba8;
		show = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/scene_effects.frag"));
		renderer.restores.push(() -> width = 0);
	}

	static function heightOf(level:Int):Int
		return LARGEST >> level;

	function widthOf(level:Int):Int {
		var w = width >> level;
		return w > 0 ? w : 1;
	}

	// A layer's glow, read from its finished image.
	function prepare(target:Int, layer:SceneLayer):Void {
		var effects = layer.effects;
		if (!effects.glows)
			return;
		if (extract == null) {
			extract = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/bloom_extract.frag"));
			shrink = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/bloom_shrink.frag"));
			grow = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/bloom_grow.frag"));
		}
		var wide = Math.round(LARGEST * renderer.frameWidth / renderer.frameHeight);
		// A window many times wider than it is high.
		wide = wide < 1 ? 1 : wide > 4 * LARGEST ? 4 * LARGEST : wide;
		if (wide != width) {
			width = wide;
			for (level in 0...LEVELS)
				create(shrunk, level);
			for (level in 0...LEVELS - 1)
				create(grown, level);
		}
		extract.textures[0] = target;
		ModelPass.writeFour(extract.program, "bloomRead", .25 / widthOf(0), .25 / heightOf(0), effects.bloomThreshold, effects.toneMapped ? 1 : 0);
		pass(extract, shrunk[0], 0);
		for (level in 1...LEVELS) {
			shrink.textures[0] = shrunk[level - 1];
			ModelPass.writeFour(shrink.program, "bloomRead", 1 / widthOf(level - 1), 1 / heightOf(level - 1), 0, 0);
			pass(shrink, shrunk[level], level);
		}
		var level = LEVELS - 1;
		while (--level >= 0) {
			grow.textures[grow.program.slotOf("bloomImage")] = shrunk[level];
			grow.textures[grow.program.slotOf("bloomWider")] = level == LEVELS - 2 ? shrunk[level + 1] : grown[level + 1];
			ModelPass.writeFour(grow.program, "bloomRead", .5 / widthOf(level + 1), .5 / heightOf(level + 1), effects.bloomRadius * WIDEST, 0);
			pass(grow, grown[level], level);
		}
	}

	function create(images:Array<Int>, level:Int):Void {
		if (images[level] != 0)
			graphics.disposeTexture(images[level]);
		images[level] = graphics.createRenderTarget(widthOf(level), heightOf(level), format, None);
	}

	function pass(draw:ImageDraw, target:Int, level:Int):Void {
		graphics.beginTargetPass(target, 0, 0, 0, 1);
		draw.draw(widthOf(level), heightOf(level));
		graphics.endTargetPass();
	}

	// A layer's image drawn over the pass with its glow and its grading.
	function draw(target:Int, layer:SceneLayer):Void {
		var effects = layer.effects,
			p = show.program,
			filter = effects.colorFilter;
		show.textures[p.slotOf("sceneImage")] = target;
		show.textures[p.slotOf("bloomImage")] = effects.glows ? grown[0] : 0;
		ModelPass.writeFour(p, "effectGrading", effects.contrast, effects.saturation, effects.glows ? effects.bloomStrength : 0, 0);
		ModelPass.writeFour(p, "effectFilter", ModelPass.linear((filter >> 16) & 0xff), ModelPass.linear((filter >> 8) & 0xff),
			ModelPass.linear(filter & 0xff), 0);
		show.draw(renderer.passWidth, renderer.passHeight);
	}
}
