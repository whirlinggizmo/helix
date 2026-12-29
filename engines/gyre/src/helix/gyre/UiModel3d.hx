package helix.gyre;

import helix.geometry.Aabb3d;
import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiModels;
import helix.gyre.renderer.UiPass;
import helix.platform.Sampling;
import helix.services.models.ModelData;

/** Represents a 3D model shown in the UI: an item in an inventory, or the hero beside it.

	The model is drawn over what is behind the node, at the node's size on the screen, so it is sharp at every size of the UI. It is in a
	layer of its own (`layer`), with its own lights and camera, and isn't lit by the scene's. By default it is drawn once and shown as an
	image from then on, which costs as little as an icon. With `live`, it is drawn each frame. The node isn't drawn while its model loads.

	```haxe
	import helix.gyre.UiModel3d;

	var item = bag.add(new UiModel3d(resources.loadModelData("assets/items/sword.glb")));
	item.setRectangle(0, 0, 64, 192);
	var hero = panel.add(new UiModel3d(heroHandle));
	hero.setRectangle(0, 0, 300, 500);
	hero.live = true;
	hero.model.animator.play("Idle", 0);
	``` */
@:allow(helix.gyre)
class UiModel3d extends UiNode {
	/** Creates a node displaying a model from its front, its size 0 by 0.

		@param modelHandle  The handle of the model's data, from `Resources.loadModelData`. */
	public function new(modelHandle:ResourceHandle<ModelData>) {
		super();
		UiPass.install();
		UiModels.install();
		shownModel = this;
		layer = new SceneLayer3d();
		layer.viewNode = this;
		layer.camera.fieldOfView = .2;
		model = layer.root.add(new Model3d(modelHandle));
		var light = layer.root.add(new DirectionalLight3d());
		light.name = "light";
		light.transform.position.set(2, 4, 5);
		light.transform.lookAt(0, 0, 0);
		light.intensity = 1.6;
		var ambient = layer.root.add(new HemisphereLight());
		ambient.name = "ambient";
		ambient.skyColor = ambient.groundColor = 0xffffffff;
		ambient.intensity = .5;
	}

	/** Gets the model shown, to turn, tint, pose or add other nodes under. Its front, +z in its file, faces the viewer. */
	public var model(default, null):Model3d;

	/** Gets the layer the model is in, with its camera, a `DirectionalLight3d` named "light" and a `HemisphereLight` named "ambient",
		which `layer.root.findChild` returns. Its bloom and grading, and its models' outlines, aren't drawn. */
	public var layer(default, null):SceneLayer3d;

	/** Gets or sets a value indicating whether the model is drawn each frame, for one that moves. False by default: it is drawn once it has
		loaded, then again when the node's size on the screen changes, and at each `redraw`. */
	public var live:Bool = false;

	/** Gets or sets a value indicating whether the camera is placed so that all of the model, with the nodes under it, is in the node's
		rectangle. True by default. It is placed when the model has loaded, when the node's size on the screen changes, and at each
		`redraw`, not as the model moves. With false, the camera is placed by the application. */
	public var framed(default, set):Bool = true;

	/** Gets or sets how much of the node's rectangle is empty on each side of the model while it is `framed`, as a part of the rectangle,
		from 0 to 0.45, clamped. 0.07 by default. */
	public var margin(default, set):Float = .07;

	/** Draws the model again at the next frame, after a change to it, its lights or its camera. It isn't required while `live`. */
	public function redraw():Void
		drawn = placed = false;

	// Whether the image displays the model as it is, and whether the camera was placed for it.
	var drawn = false;
	var placed = false;
	// The model's image, 0 until drawn, its size in pixels, whether it has its own depth and samples, as a live one's does, and the count
	// of the images' losses it was drawn at (UiModels.losses).
	var image = 0;
	var imageWidth = 0;
	var imageHeight = 0;
	var imageLive = false;
	var imageLosses = 0;
	// The frame the node was last in the played scene's UI (UiModels.frame).
	var seenAt = 0;

	static var bounds:Null<Aabb3d> = null;

	function set_framed(value:Bool):Bool {
		redraw();
		return framed = value;
	}

	function set_margin(value:Float):Float {
		redraw();
		return margin = value > 0 ? value < .45 ? value : .45 : 0;
	}

	// The camera placed on +z before the model's box, as near as all of it fits in the rectangle inside the margin.
	function placeCamera():Void {
		if (placed || !framed)
			return;
		placed = true;
		if (bounds == null)
			bounds = new Aabb3d();
		if (model.computeBounds(bounds) == null)
			return;
		var camera = layer.camera, box = bounds;
		var inside = Math.tan(camera.fieldOfView / 2) * (1 - 2 * margin),
			deep = (box.maxZ - box.minZ) / 2;
		var away = Math.max(box.maxY - box.minY, (box.maxX - box.minX) * laidHeight / laidWidth) / 2 / inside;
		if (!(away > 0))
			away = 1;
		camera.transform.position.set((box.minX + box.maxX) / 2, (box.minY + box.maxY) / 2, box.maxZ + away);
		camera.transform.rotation.set(0, 0, 0, 1);
		camera.near = away * .1;
		camera.far = (away + deep * 2) * 4;
	}

	// The model's image drawn over the node, its corners on the screen's pixels, so each of its pixels is one of the screen's.
	override function draw(renderer:Renderer, opacity:Float):Void {
		if (image == 0)
			return;
		var quads = renderer.useQuads();
		var left = laidLeft, top = laidTop, right = left + laidWidth, bottom = top + laidHeight;
		if (quads.measureView(renderer) > 0) {
			left = quads.snapX(left);
			top = quads.snapY(top);
			right = quads.snapX(right);
			bottom = quads.snapY(bottom);
		}
		// The image's colors are multiplied by its alpha, so the opacity multiplies both.
		var part = Math.round(opacity * 255);
		quads.addSampledCorners(image, Sampling.LINEAR, UiModels.PROGRAM, left, top, left, bottom, right, bottom, right, top, 0, 0, 1, 1,
			0xff000000 | part * 0x010101, opacity);
	}

	// The layer's nodes disposed with the node, and its image at the next frame's start.
	override function disposeTree():Void {
		super.disposeTree();
		layer.scene = null;
		layer.disposeNodes();
		UiModels.retire(this);
	}
}
