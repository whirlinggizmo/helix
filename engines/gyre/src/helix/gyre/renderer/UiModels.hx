package helix.gyre.renderer;

import helix.platform.Blend;
import helix.platform.BlendFactor;
import helix.platform.IGraphics;
import helix.services.shaders.Shader;

/** The images of the UI's models (`UiModel3d`), drawn before the scene's layers.

	A model's layer is drawn over a clear image, so the image's colors are multiplied by its alpha, at an edge too, and it is drawn over the
	UI with a blend that reads them so. A live model has an image with depth and samples of its own. The others are drawn into one that they share, then
	copied into an image without either, as a bag of items would otherwise occupy several times the memory.

	Installed by the first `UiModel3d`, so an application without one doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class UiModels {
	/** The quad batch's program for these images (`QuadBatch.pipelines`). */
	static inline final PROGRAM = 4;

	// The samples of a model's edges, where the GPU has as many.
	static inline final SAMPLES = 4;
	// The most pixels an image is wide or high.
	static inline final LARGEST = 4096;

	static var installed:Null<UiModels> = null;
	// The frames counted, by which a node that left the scene's UI is found.
	static var frame = 0;
	// Counted as the images are lost with the context, or a resource is replaced, after either of which every model is drawn again.
	static var losses = 0;
	// The images of disposed nodes, disposed at the next frame.
	static final retired:Array<Int> = [];

	final renderer:Renderer;
	final graphics:IGraphics;
	final samples:Int;
	final copy:ImageDraw;
	// The nodes in the scene's UI at the last frame.
	var nodes:Array<UiModel3d> = [];
	// The image the models that aren't live are drawn into, 0 while there isn't one, its size, and the frame it was last drawn into.
	var shared = 0;
	var sharedWidth = 0;
	var sharedHeight = 0;
	var sharedAt = 0;

	static function install():Void
		if (Renderer.drawUiModels == null)
			Renderer.drawUiModels = draw;

	static function retire(node:UiModel3d):Void {
		if (node.image != 0)
			retired.push(node.image);
		node.image = 0;
	}

	// Before a frame's layers: the models in the scene's UI that are live or have to be drawn again, drawn.
	static function draw(renderer:Renderer, scene:Scene):Void {
		if (scene.owner == null)
			return;
		if (installed == null || installed.renderer != renderer)
			installed = new UiModels(renderer);
		installed.drawAll(scene);
	}

	function new(renderer:Renderer) {
		this.renderer = renderer;
		graphics = renderer.graphics;
		samples = Std.int(Math.min(SAMPLES, graphics.getMaxRenderTargetMsaaSampleCount(Rgba8)));
		copy = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/ui_model.frag"));
		var quads = renderer.useQuads();
		quads.pipelines[PROGRAM] = quads.createPipeline(quads.useProgram(), new Blend(BlendFactor.One, BlendFactor.OneMinusSourceAlpha));
		renderer.restores.push(() -> losses++);
		renderer.resources.replaceListeners.push((_, _) -> losses++);
		losses++;
	}

	function drawAll(scene:Scene):Void {
		for (image in retired)
			graphics.disposeTexture(image);
		retired.resize(0);
		frame++;
		visit(scene.ui, scene, scene.ui.visible && scene.ui.opacity > 0);
		// A node that left the UI since the last frame isn't in the scene.
		var count = 0;
		for (node in nodes)
			if (node.seenAt == frame)
				nodes[count++] = node;
			else
				node.layer.scene = null;
		nodes.resize(count);
		if (shared != 0 && sharedAt != frame) {
			graphics.disposeTexture(shared);
			shared = 0;
		}
	}

	// The models under a node, each in the scene as its layers are, so its animations play. Those that aren't visible aren't drawn.
	function visit(node:UiNode, scene:Scene, visible:Bool):Void
		for (child in node.children) {
			var shown = visible && child.visible && child.opacity > 0;
			var model = child.shownModel;
			if (model != null) {
				var entered = model.layer.scene != scene;
				if (entered) {
					if (model.layer.scene == null)
						nodes.push(model);
					model.layer.scene = scene;
				}
				model.seenAt = frame;
				// A model with an animator is posed at the next frame, as its layer is in the scene from now on, and isn't drawn in its bind pose.
				// While the scene's shaders are compiled, a model waits as the layers do.
				if (shown && Program.ahead == null && !(entered && model.model.posing != null))
					update(model, scene.owner.window);
			}
			if (child.children.length > 0)
				visit(child, scene, shown);
		}

	// A visible node's model drawn when it is live, or its image doesn't show it as it is.
	function update(node:UiModel3d, window:helix.services.window.Window):Void {
		node.layOut();
		var width = Math.round(node.laidWidth * window.viewportWidth / window.visibleWidth),
			height = Math.round(node.laidHeight * window.viewportHeight / window.visibleHeight);
		if (width <= 0 || height <= 0)
			return;
		width = width < LARGEST ? width : LARGEST;
		height = height < LARGEST ? height : LARGEST;
		var resized = node.imageWidth != width || node.imageHeight != height,
			lost = node.imageLosses != losses;
		if (resized || lost)
			node.redraw();
		if (node.drawn && !node.live && !node.imageLive)
			return;
		var loading = isLoading(node.layer.root);
		if (loading && (!node.live || isLoading(node.model, false)))
			return;
		node.placeCamera();
		if (resized || lost || node.imageLive != node.live || node.image == 0) {
			if (node.image != 0)
				graphics.disposeTexture(node.image);
			node.image = node.live ? graphics.createRenderTarget(width, height, Rgba8, Buffer,
				samples) : graphics.createRenderTarget(width, height, Rgba8, None);
			node.imageWidth = width;
			node.imageHeight = height;
			node.imageLive = node.live;
			node.imageLosses = losses;
		}
		ModelPass.incomplete = false;
		if (node.live)
			drawLayer(node.layer, node.image, width, height);
		else {
			useShared(width, height);
			drawLayer(node.layer, shared, width, height);
			copy.textures[0] = shared;
			graphics.beginTargetPass(node.image, 0, 0, 0, 0);
			copy.draw(width, height);
			graphics.endTargetPass();
		}
		node.drawn = !loading && !ModelPass.incomplete;
		// What loads later may reach further than what is there.
		if (!node.drawn)
			node.placed = false;
	}

	// Whether the data of a model, or of one under it, loads.
	static function isLoading(node:Node3d, below = true):Bool {
		if (node.drawsMeshes) {
			var handle = (cast node : Model3d).modelHandle;
			if (handle != ResourceHandle.none && !handle.ready && !handle.failed)
				return true;
		}
		if (below)
			for (child in node.children)
				if (isLoading(child))
					return true;
		return false;
	}

	// The shared image at a size.
	function useShared(width:Int, height:Int):Void {
		sharedAt = frame;
		if (shared != 0 && sharedWidth == width && sharedHeight == height)
			return;
		if (shared != 0)
			graphics.disposeTexture(shared);
		shared = graphics.createRenderTarget(width, height, Rgba8, Buffer, samples);
		sharedWidth = width;
		sharedHeight = height;
	}

	// A layer drawn over a clear image, its shadows' passes before.
	function drawLayer(layer:SceneLayer3d, target:Int, width:Int, height:Int):Void {
		if (!layer.visible) {
			graphics.beginTargetPass(target, 0, 0, 0, 0);
			graphics.endTargetPass();
			return;
		}
		layer.prepare(renderer);
		graphics.beginTargetPass(target, 0, 0, 0, 0);
		renderer.passWidth = width;
		renderer.passHeight = height;
		renderer.wholePass = true;
		layer.draw(renderer, true);
		renderer.wholePass = false;
		renderer.passWidth = renderer.frameWidth;
		renderer.passHeight = renderer.frameHeight;
		graphics.endTargetPass();
	}
}
