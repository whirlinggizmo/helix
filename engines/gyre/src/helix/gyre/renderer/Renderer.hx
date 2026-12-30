package helix.gyre.renderer;

import helix.gyre.Performance;
import helix.platform.IGraphics;

/** Gyre's renderer: a frame drawn on helix-platform's `IGraphics`: each layer's work before the screen's pass, such as its shadows'
	passes, then the screen cleared to the scene's background, each layer drawn first to last (or first into an image of the settings'
	resolution and samples, `SceneImages`), the scene's UI over them, then the
	overlays: the Fade transition's color and the failed loads' list.

	The application constructs it, and its parts are installed by use: the 3D layers' walk by the first `Camera3d.follow` or `Model3d`
	(`SceneWalk`), the models' pass and the meshes' GPU copies by the first `Model3d` (`ModelPass`, `GpuMeshes`), the blended pass by the
	first `Sprite3d` or the first material blended (`BlendedPass`), the sprites' draws by the first `Sprite3d` (`SpriteDraws`), the
	particles' by the first `ParticleEmitter3d` (`Emitters`, `EmitterDraws`), the
	shadows by the first light casting them (`ShadowPasses`), the surface shaders' programs by the first surface shader
	(`SurfaceShaders`), the sprites drawn with a material by the first sprite's material (`SpriteMaterials`), the decals by the first `Decal3d` (`Decals`), the GPU copies of the images by the first image drawn, the fonts' atlases by the first glyph, the quad batch by the first quad, the UI's
	pass by the first UI node that draws (`UiPass.install`), the Fade's overlay by the first Fade (`SceneFade`) and the failed loads' by
	`Application.failedLoadsDisplayed` (`FailedLoads`), so an application without one doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class Renderer {
	// The UI's pass, set by the first UI node that draws. Without an initial value, as hxcpp resets a static's initial value after the
	// __init__s.
	static var drawUi:Null<(renderer:Renderer, scene:Scene) -> Void>;

	// The 3D layers' walk and their draws, set by the first follow or model (SceneWalk.installPlacing): before the screen's pass, a
	// layer's follow and its shadows' passes; in it, the layer's nodes placed as drawn and its models and sprites drawn, the depth
	// cleared first unless it is the first layer drawn (first). Without initial values, as drawUi.
	static var walk3d:Null<(renderer:Renderer, layer:SceneLayer3d) -> Void>;
	static var draw3d:Null<(renderer:Renderer, layer:SceneLayer3d, first:Bool) -> Void>;

	// The images of the UI's models drawn before the layers, set by the first (UiModels.install). Without an initial value, as drawUi.
	static var drawUiModels:Null<(renderer:Renderer, scene:Scene) -> Void>;

	// The scene's 3D layers hidden as a frame begins (drawing true) and shown again as it ends, while the scene's shaders are compiled
	// (SceneShaders). Without an initial value, as drawUi.
	static var holdLayers:Null<(scene:Scene, drawing:Bool) -> Void>;

	final graphics:IGraphics;
	final resources:Resources;
	// The frame's size, in framebuffer pixels.
	var frameWidth = 1;
	var frameHeight = 1;
	// The size of the pass being drawn, in pixels: the frame's in the screen's pass, or an image's (SceneImages).
	var passWidth = 1;
	var passHeight = 1;
	// Whether the pass is drawn over all of it, not over the window's viewport: the image of a model in the UI (UiModels).
	var wholePass = false;
	// The layers drawn into images before the screen's pass, the last one drawn over the screen first in it, and the images' settings
	// changed, set by the first setting that requires an image (SceneImages.apply); and the first layer drawn in the screen's pass.
	var drawLayers:Null<Scene->Void> = null;
	var drawImage:Null<Void->Void> = null;
	var changeImages:Null<Void->Void> = null;
	var screenLayer = 0;

	// The images a layer's effects are drawn through, created at a scene's first layer with one, set by the first effect (SceneEffects.install).
	// Without an initial value, as drawUi.
	static var useEffects:Null<(renderer:Renderer, scene:Scene) -> Void>;
	// The same for the first layer with an outlined model, set by the first outline (Outlines.change).
	static var useOutlines:Null<(renderer:Renderer, scene:Scene) -> Void>;

	// What the light of the 3D layer being drawn is multiplied by, and whether the layer has a bloom, for which how far past white a surface is
	// is written (output.glsl).
	var exposure = 1.;
	var glowing = false;
	// Whether its light is tone mapped.
	var toneMapped = true;
	var installedImages:Null<GpuImages> = null;
	var installedQuads:Null<QuadBatch> = null;
	var installedFonts:Null<GpuFonts> = null;
	// The TrueType fonts' glyphs at the sizes they are drawn at, installed by the first TrueType font (SharpText.use).
	var sharpGlyphs:Null<SharpGlyphs> = null;
	// The size of the viewport applied by applyWindowViewport, in the pass's pixels.
	var viewportWidth = 1;
	var viewportHeight = 1;
	var installedMeshes:Null<GpuMeshes> = null;
	var installedModelPass:Null<ModelPass> = null;
	// The shadows' passes, installed by the first shadow drawn. It doesn't have an initial value, so an application without shadows
	// doesn't set it.
	var installedShadows:Null<ShadowPasses>;
	// The sprites' program, installed by the first sprite drawn. It doesn't have an initial value, so an application without sprites
	// doesn't set it.
	var installedSprites:Null<SpriteDraws>;
	// The particles' program, installed by the first emitter drawn. It doesn't have an initial value, as installedSprites.
	var installedEmitters:Null<EmitterDraws>;
	// The trails' program, installed by the first trail drawn. It doesn't have an initial value, as installedSprites.
	var installedTrails:Null<Trails>;
	// The depth's clear between two layers, installed by the first layer drawn after another. It doesn't have an initial value, as
	// installedSprites.
	var installedDepthClear:Null<DepthClear>;
	// The surface shaders' programs, installed by the first surface shader. It doesn't have an initial value, as installedSprites.
	var installedSurfaces:Null<SurfaceShaders>;
	// The squares the sprites with a material are drawn as, installed by the first one drawn. It doesn't have an initial value, as
	// installedSprites.
	var installedSpriteMaterials:Null<SpriteMaterials>;
	// The decals' draws, installed by the first decal drawn. It doesn't have an initial value, as installedSprites.
	var installedDecals:Null<Decals>;
	// The lost contexts counted, by the first image batch drawn from its copy, so a batch's copy created before one is created again
	// and not disposed. It doesn't have an initial value, as installedSprites.
	var staticBatchRestores:Null<Array<Int>>;
	// The overlays, each set by its part's installation: the Fade transition's color, then the failed loads' list.
	var drawFade:Null<Void->Void> = null;
	var drawFailures:Null<Void->Void> = null;
	// What each part installed creates again after a lost context, in the order the parts were installed: a hook each part adds, so
	// the frame doesn't name a part.
	final restores:Array<Void->Void> = [];
	// What each part installed starts each frame with, a hook as restores are.
	final starts:Array<Void->Void> = [];

	function new(graphics:IGraphics, resources:Resources) {
		this.graphics = graphics;
		this.resources = resources;
	}

	// Draws a frame: the parts' starts, the visible layers' work before the screen's pass, last to first, when a scene is entered, then
	// the view cleared to the background, then the visible layers drawn first to last and the scene's UI, then the overlays, then the
	// frame ended and presented.
	function drawFrame(scene:Null<Scene>, background:Int, width:Int, height:Int):Void {
		frameWidth = width;
		frameHeight = height;
		passWidth = width;
		passHeight = height;
		screenLayer = 0;
		for (start in starts)
			start();
		var holding = holdLayers;
		if (holding != null && scene != null)
			holding(scene, true);
		if (scene != null) {
			if (drawUiModels != null)
				drawUiModels(this, scene);
			var layers = scene.sceneLayers;
			var i = layers.length;
			while (i-- > 0)
				if (layers[i].visible)
					layers[i].prepare(this);
			if (useEffects != null)
				useEffects(this, scene);
			if (useOutlines != null)
				useOutlines(this, scene);
			if (drawLayers != null)
				drawLayers(scene);
		}
		graphics.beginFrame(width, height, background);
		if (scene != null) {
			if (drawImage != null)
				drawImage();
			drawSceneLayers(scene, screenLayer, scene.sceneLayers.length);
		}
		if (scene != null && drawUi != null)
			drawUi(this, scene);
		if (holding != null && scene != null)
			holding(scene, false);
		if (drawFade != null)
			drawFade();
		if (drawFailures != null)
			drawFailures();
		var presentStart = Performance.now();
		graphics.endFrame();
		graphics.present();
		Performance.counting.presentTime += Performance.now() - presentStart;
	}

	// The visible layers of a scene from one to another (excluded) drawn in the pass, first to last.
	function drawSceneLayers(scene:Scene, from:Int, to:Int):Void {
		var first = true;
		for (i in from...to) {
			var layer = scene.sceneLayers[i];
			if (layer.visible) {
				layer.draw(this, first);
				first = false;
			}
		}
	}

	// The viewport the scenes are drawn in set, in the pass being drawn: the window's, scaled to the pass's size.
	function applyWindowViewport(window:helix.services.window.Window):Void {
		if (wholePass) {
			viewportWidth = passWidth;
			viewportHeight = passHeight;
			graphics.applyViewport(0, 0, passWidth, passHeight);
			return;
		}
		var across = passWidth / frameWidth, up = passHeight / frameHeight;
		var left = Math.round(window.viewportX * across),
			right = Math.round((window.viewportX + window.viewportWidth) * across),
			top = Math.round(window.viewportY * up),
			bottom = Math.round((window.viewportY + window.viewportHeight) * up);
		viewportWidth = right > left ? right - left : 1;
		viewportHeight = bottom > top ? bottom - top : 1;
		graphics.applyViewport(left, passHeight - bottom, viewportWidth, viewportHeight);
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
			starts.push(quads.startFrame);
			installedQuads = quads;
		}
		return installedQuads;
	}

	// The GPU copies of the meshes, installed by the first model drawn.
	function useMeshes():GpuMeshes {
		if (installedMeshes == null) {
			var meshes = new GpuMeshes(graphics, resources);
			restores.push(meshes.restored);
			installedMeshes = meshes;
		}
		return installedMeshes;
	}

	// The models' pass, installed by the first model drawn.
	function useModelPass():ModelPass {
		if (installedModelPass == null)
			installedModelPass = new ModelPass(this);
		return installedModelPass;
	}

	// The shadows' passes, installed by the first shadow drawn.
	function useShadows():ShadowPasses {
		if (installedShadows == null)
			installedShadows = new ShadowPasses(this);
		return installedShadows;
	}

	// The sprites' program, installed by the first sprite drawn.
	function useSprites():SpriteDraws {
		if (installedSprites == null)
			installedSprites = new SpriteDraws(this);
		return installedSprites;
	}

	// The particles' program, installed by the first emitter drawn.
	function useEmitters():EmitterDraws {
		if (installedEmitters == null)
			installedEmitters = new EmitterDraws(this);
		return installedEmitters;
	}

	// The depth's clear between two layers, installed by the first layer drawn after another.
	function useDepthClear():DepthClear {
		if (installedDepthClear == null)
			installedDepthClear = new DepthClear(this);
		return installedDepthClear;
	}

	// The GPU copies of the fonts' atlases, installed by the first glyph drawn.
	function useFonts():GpuFonts {
		if (installedFonts == null) {
			var fonts = new GpuFonts(graphics, resources);
			restores.push(fonts.restored);
			installedFonts = fonts;
		}
		return installedFonts;
	}

	// The disk's and the ring's textures a stick is drawn with, 64 by 64, created at their first use; 0 until then.
	var diskTexture = 0;
	var ringTexture = 0;
	// Whether a lost context forgets the disks' textures, set at their first use.
	var disksRestored = false;

	// The texture of a white disk (ring false) or a white ring a twelfth of its size thick (ring true), its edge antialiased, created at
	// its first use.
	function useDisk(ring:Bool):Int {
		if (diskTexture == 0) {
			if (!disksRestored) {
				disksRestored = true;
				restores.push(() -> diskTexture = ringTexture = 0);
			}
			diskTexture = graphics.createTexture(DISK_SIZE, DISK_SIZE, [disk(false)]);
			ringTexture = graphics.createTexture(DISK_SIZE, DISK_SIZE, [disk(true)]);
		}
		return ring ? ringTexture : diskTexture;
	}

	static inline final DISK_SIZE = 64;

	// A disk's or a ring's texels: white, each texel's coverage as alpha.
	static function disk(ring:Bool):haxe.io.Bytes {
		var pixels = haxe.io.Bytes.alloc(DISK_SIZE * DISK_SIZE * 4),
			centre = DISK_SIZE / 2,
			outer = centre - 1,
			inner = outer - DISK_SIZE / 12;
		for (y in 0...DISK_SIZE)
			for (x in 0...DISK_SIZE) {
				var dx = x + .5 - centre, dy = y + .5 - centre;
				var d = Math.sqrt(dx * dx + dy * dy);
				var a = Math.max(0, Math.min(1, outer - d + .5));
				if (ring)
					a = Math.min(a, Math.max(0, Math.min(1, d - inner + .5)));
				var at = (y * DISK_SIZE + x) * 4;
				pixels.fill(at, 3, 255);
				pixels.set(at + 3, Math.round(a * 255));
			}
		return pixels;
	}

	// After a lost context (`GraphicsRestored`): every texture and static buffer is created again at its next use.
	function restored():Void
		for (restore in restores)
			restore();
}
