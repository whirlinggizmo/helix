package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.Walk2d;
import helix.math.Vector2;

/** Represents a layer of 2D nodes: a tree and the camera it is drawn through.

	The layer's unit is one design pixel at a zoom of 1, `x` grows to the right and `y` downward, as in the UI, and a turn is in radians,
	clockwise on the screen. The camera's position is the middle of the view, and a new layer's camera displays the layer's origin at the
	window's top left corner, so a sprite at 100, 80 is drawn where a `UiImage` at 100, 80 is.

	A 2D layer is drawn at its place in the scene's layers: over the layers before it and under those after it, and under the UI. Its
	nodes are drawn in the tree's order (`Node2d.sortChildrenByY`, `Node2d.zIndex`), without the depth: a 2D layer doesn't test or write
	the depth, and a 3D layer after it clears the depth as it does after any layer.

	```haxe
	class Level extends Scene {
		final world = new Layer2d();

		override function enter() {
			addLayer(world);
			var ship = world.root.add(new Sprite2d(application.resources.loadImageData("ship.png")));
			world.camera.follow(ship, 0, 0);
		}
	}
	``` */
@:allow(helix.gyre)
class Layer2d extends Layer {
	/** Creates a layer with an empty tree and its camera. */
	public function new() {
		super();
		Layer.installSteps();
		root = new Node2d();
		root.rootOf = this;
		camera = root.add(new Camera2d());
		camera.layer = this;
	}

	/** Gets the root of the layer's 2D nodes. A node is drawn while it is under the root and visible. */
	public var root(default, null):Node2d;

	/** Gets the camera the layer's nodes are drawn through. It is a child of `root`. Its position is half the window's visible area
		until the application moves it, so the layer's origin is the window's top left corner. */
	public var camera(default, null):Camera2d;

	/** Converts a place in the window's design pixels into the layer's units, through the layer's camera as drawn this frame: where a
		click or a tap lands in the layer.

		@param x  The place's x, in design pixels, as `Window.toDesignX` returns it.
		@param y  The place's y, in design pixels.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The place, in the layer's units. */
	public function computeWorldPoint(x:Float, y:Float, ?out:Vector2):Vector2 {
		Walk2d.computeView(camera);
		var worldX = Walk2d.toWorldX(x, y), worldY = Walk2d.toWorldY(x, y);
		return out == null ? new Vector2(worldX, worldY) : out.set(worldX, worldY);
	}

	/** Converts a place in the layer's units into the window's design pixels, as the camera draws it this frame: where a UI node is
		placed over a node of the layer.

		@param x  The place's x, in the layer's units.
		@param y  The place's y.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The place, in design pixels, as `Window.toDesignX` returns them. A UI node at the top left of the scene's UI is at
			`Window.visibleX` and `Window.visibleY` in these pixels. */
	public function computeWindowPoint(x:Float, y:Float, ?out:Vector2):Vector2 {
		Walk2d.computeView(camera);
		var windowX = Walk2d.toWindowX(x, y), windowY = Walk2d.toWindowY(x, y);
		return out == null ? new Vector2(windowX, windowY) : out.set(windowX, windowY);
	}

	// The layer's sprites of the frame, in the order the walk collects them, and the order they are drawn in: their indices, sorted by
	// their z indices' sums when a sum isn't 0. Retained for the layer, so a frame doesn't allocate once they have grown.
	final drawnNodes:Array<Node2d> = [];
	final drawnOrder:Array<Int> = [];
	var drawnCount = 0;

	override function added():Void
		Walk2d.placeCamera(camera);

	override function prepare(renderer:Renderer):Void
		Walk2d.prepare(this);

	override function draw(renderer:Renderer, first:Bool):Void
		Walk2d.draw(renderer, this);

	override function recordSteps(after:Bool):Void
		Walk2d.record(root, after);

	override function endSteps(fraction:Float):Void
		Walk2d.endSteps(this, fraction);

	override function disposeNodes():Void
		root.dispose();
}
