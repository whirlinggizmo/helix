package helix.render.effects;

import helix.render.Renderer;
import helix.render.Texture2d;

/** Provides post-processing: a frame drawn into a texture, passed through a chain of screen effects and resolved into the current pass.

	An application draws its scene into a render target, an RGBA16F one for HDR (`Renderer.createRenderTarget(width, height, Rgba16f)`),
	whose 3D is then linear light that isn't exposed or tone mapped (`Batch3d`), and calls `draw` with it where the result belongs: the
	screen's pass, usually, before the HUD. The chain executes in three steps:

	1. its **linear** effects (`ScreenEffect.linear`: `BloomEffect`, a linear `ShaderEffect`), in their order in `effects`, on linear light;
	2. the **resolve**: the renderer's `exposure`, then its `toneMapping`, then the sRGB encode, every chain's, so a chain without
	   effects is the resolve alone; the same pair `Batch3d` applies drawing straight into an sRGB target, read at each `draw`;
	3. its **display** effects (`ColorGradeEffect`, `FxaaEffect`, a `ShaderEffect`), in their order, on encoded colors, the last drawn
	   into the current pass.

	An RGBA8 source is display colors already: it is decoded for the linear effects and not tone mapped. Each step but the last draws into
	an intermediate target the chain retains, sized to the source, as a target pass recorded before the current one, so `draw` may be
	called in the middle of the screen's pass. It doesn't execute a loop or read a clock: the time passed to it is what effects animate
	by.

	```haxe
	var scene = renderer.createRenderTarget(width, height, Rgba16f);
	var post = new PostProcess(renderer);
	post.effects.push(new BloomEffect());
	renderer.toneMapping = AgX;
	// each frame:
	renderer.beginFrame(width, height, 0xff000000);
	renderer.beginTarget(scene, 0xff000000);
	batch3d.begin(camera);
	drawWorld();
	batch3d.end();
	renderer.endTarget();
	post.draw(scene, time.elapsed);
	batch2d.begin(); // the HUD, after the resolve, untouched by it
	drawHud();
	batch2d.end();
	renderer.endFrame();
	``` */
class PostProcess {
	/** Gets the effects, in order; the application adds, removes and reorders them. Each is drawn while its `enabled` is set. */
	public final effects:Array<ScreenEffect> = [];

	/** Creates an empty chain over a renderer: the resolve alone.

		@param renderer  The renderer it records into. */
	public function new(renderer:Renderer) {}

	/** Passes a frame through the chain and draws the result over the current pass's viewport.

		@param source  The frame: a render target drawn this frame, or any texture.
		@param time  Optional. Seconds the effects animate by; defaults to 0.
		@throws String  A frame isn't being recorded, a batch is open, or the source is the current pass's target. */
	public function draw(source:Texture2d, time = 0.):Void {
		throw "helix-render: PostProcess.draw is not yet built (stage 5, post-processing)";
	}

	/** Frees its intermediate targets; the effects stay their owner's. */
	public function dispose():Void {
		throw "helix-render: PostProcess.dispose is not yet built (stage 5, post-processing)";
	}
}
