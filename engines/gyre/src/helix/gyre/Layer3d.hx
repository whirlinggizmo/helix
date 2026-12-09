package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.SceneWalk;

/** Represents a layer of 3D nodes: a tree and the camera it is drawn from.

	The layer's lights light its own nodes alone, and its shadows are cast by its own nodes. The depth is cleared before the layer is
	drawn, so its nodes are drawn over the layers before it.

	```haxe
	class PlayScene extends Scene {
		final world = new Layer3d();

		override function enter() {
			addLayer(world);
			var barrel = world.root.add(new Model3d(application.resources.loadModelData("assets/models/barrel.glb")));
			world.camera.follow(barrel, 0, 4, 8);
		}
	}
	``` */
@:allow(helix.gyre)
class Layer3d extends Layer {
	/** Creates a layer with an empty tree and its camera. */
	public function new() {
		super();
		root = new Node3d();
		root.rootOf = this;
		camera = root.add(new Camera3d());
		camera.layer = this;
		camera.transform.position.set(0, 10, 0);
	}

	/** Gets the root of the layer's 3D nodes. A node is drawn while it is under the root and visible. */
	public var root(default, null):Node3d;

	/** Gets the camera the layer's nodes are drawn from. It is a child of `root`. By default it is placed 10 world units above the
		origin, facing down the -z axis. */
	public var camera(default, null):Camera3d;

	// The layer's shadows of the frame, retained by the shadows' passes (ShadowPasses) for the layer's draws: each casting light's first
	// layer of the shadow map and kind, how many lights cast, the frame's number the passes wrote, and the shadow map. They don't have
	// initial values, so an application without shadows doesn't set them.
	var shadowCasters:Null<Array<Float>>;
	var shadowCastCount:Int;
	var shadowStamp:Int;
	var shadowMap:Int;

	override function prepare(renderer:Renderer):Void
		if (Renderer.walk3d != null)
			Renderer.walk3d(renderer, this);

	override function draw(renderer:Renderer, first:Bool):Void
		if (Renderer.draw3d != null)
			Renderer.draw3d(renderer, this, first);

	override function recordSteps(after:Bool):Void
		SceneWalk.record(root, after);

	override function endSteps(fraction:Float):Void {
		SceneWalk.fraction = fraction;
		if (SceneWalk.followSteps != null)
			SceneWalk.followSteps(this);
	}

	override function disposeNodes():Void
		root.dispose();
}
