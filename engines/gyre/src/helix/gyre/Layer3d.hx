package helix.gyre;

import helix.geometry.Ray3d;
import helix.geometry.RayHit3d;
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

	/** Returns the nearest model or sprite drawn at a place in the window's design pixels, where a click or a tap lands on the layer.

		Each node is tested where it is drawn this frame, through the camera as drawn, between its `near` and `far` distances. A model is
		hit on its triangles, but not on the sides that face away from the camera, as they aren't drawn. An animated model is hit in the
		pose last drawn, as the animations are advanced after `Scene.update`. A sprite is hit within its rectangle. Particles and lights
		aren't hit. Of two nodes at the same distance, the later in the tree's order is returned.

		A node isn't hit while the node or a node above it isn't visible, or has `Node3d.pickable` false. A model or a sprite whose
		resources load isn't hit, and one whose image failed is hit where its magenta is drawn. The pixels of an image and the alpha of a
		color aren't read, so a transparent surface is hit. A vertex a surface shader moves is hit where it is before its `vertex`
		function.

		_Note that the UI and the scene's other layers aren't tested: an application tests the UI first, then the layers from the last to
		the first._

		@param x  The place's x, in design pixels, as `Window.toDesignX` returns it.
		@param y  The place's y, in design pixels.
		@param out  Optional. The hit written to, unchanged when there isn't one: its point and its distance from the camera, in world
			units, and the normal of the triangle or the sprite, toward the camera.
		@return  The node, or null when there isn't one at the place, when the place is outside the window's visible area, or when the
			layer isn't drawn: outside an entered scene, or not visible. */
	public function pick(x:Float, y:Float, ?out:RayHit3d):Null<Node3d>
		return helix.gyre.renderer.Pick3d.pick(this, x, y, out);

	/** Returns the nearest model or sprite a ray hits, for a line of sight or a shot. See `pick` for the node at a place in the window.

		The nodes are tested as `pick` tests them, from the ray's origin on, in the camera's view or outside it. A sprite is placed
		facing the layer's camera, and is hit from both sides.

		With a direction from one place to another, not normalized, a hit at a distance below 1 is between the two.

		@param ray  The ray, in world units. Its direction may be of any length but 0.
		@param out  Optional. The hit written to, unchanged when there isn't one: its point in world units, its distance in the
			direction's lengths (world units for a direction of length 1), and the normal of the triangle or the sprite, toward the
			ray's origin.
		@return  The node, or null when the ray doesn't hit one, or when the layer isn't drawn: outside an entered scene, or not
			visible. */
	public function pickRay(ray:Ray3d, ?out:RayHit3d):Null<Node3d>
		return helix.gyre.renderer.Pick3d.pickRay(this, ray, out);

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
