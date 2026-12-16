package helix.gyre;

import helix.geometry.Frustum;
import helix.geometry.Ray3d;
import helix.gyre.renderer.CameraView;
import helix.gyre.renderer.SceneWalk;
import helix.math.Matrix4;
import helix.math.Vector3;

/** Represents the point of view a 3D layer's nodes are drawn from. A layer has one, `SceneLayer3d.camera`.

	The view's aspect follows the window. The vertical field of view is retained when the window is resized, so the same height of the
	world is framed at every size. */
class Camera3d extends Node3d {
	/** Gets or sets the vertical field of view, in radians, from 0.01 to 3, clamped. π/4 by default. */
	public var fieldOfView(default, set):Float = Math.PI / 4;

	/** Gets or sets the nearest distance drawn, in world units. 0.1 by default. */
	public var near:Float = 0.1;

	/** Gets or sets the farthest distance drawn, in world units. 1000 by default. */
	public var far:Float = 1000;

	/** Gets the node followed, or null when the camera isn't following one. */
	@:allow(helix.gyre)
	public var target(default, null):Node3d = null;

	/** Gets the camera's offset from the node followed, in world units. It is read and set in place
		(`camera.followOffset.set(0, 11.5, 8)`). */
	public var followOffset(default, null):Vector3 = new Vector3();

	/** Gets or sets how many seconds the camera requires to cover most of the distance to the followed node. 0.15 by default. At 0 the
		camera is
		moved at once. A negative value is clamped to 0. */
	public var followSmoothing(default, set):Float = 0.15;

	/** Follows a node. Each frame the camera is moved toward the node's drawn position plus `followOffset`, and rotated to face the
		node. The drawn position is used, so a node moved in fixed steps is followed without a judder.

		The camera is moved after the fixed steps and before `update`, so `project`, `computeRay` and `isInView` in `update` read
		the camera of this frame. When `update` moves the node or the camera, the move is computed again before the frame is drawn,
		once a frame.

		The first frame after a new target is set places the camera at once. The camera moves by the game's seconds, so it stays while
		the scene is paused, unless its `processMode` is `Always`. A disposed target ends the follow.

		@param target  The node to follow, or null to stop following.
		@param offsetX  The camera's offset from the node on x, in world units.
		@param offsetY  The offset on y.
		@param offsetZ  The offset on z. */
	public function follow(target:Node3d, offsetX:Float, offsetY:Float, offsetZ:Float):Void {
		if (refused("follow"))
			return;
		if (target != this.target)
			following = false;
		this.target = target;
		followOffset.set(offsetX, offsetY, offsetZ);
		if (target != null)
			SceneWalk.installWalk();
	}

	/** Returns whether a point in the world is in the camera's view.

		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param margin  Optional. A point this far outside the view is still counted as in view, in world units. 0 by default. */
	public function isInView(x:Float, y:Float, z:Float, margin:Float = 0):Bool {
		var planes = CameraView.computeFrustum(this).planes;
		for (plane in 0...6) {
			var at = plane * 4;
			if (planes[at] * x + planes[at + 1] * y + planes[at + 2] * z + planes[at + 3] < -margin)
				return false;
		}
		return true;
	}

	/** Computes the ray from the camera through a point of the design size, for picking.

		@param x  The point's x, in design pixels.
		@param y  The point's y, in design pixels.
		@param out  Optional. The ray written to. Created when omitted.
		@return  The ray. */
	public function computeRay(x:Float, y:Float, ?out:Ray3d):Ray3d {
		var lens = CameraView.prepare(this);
		var viewX = (x - CameraView.left) / CameraView.width * 2 - 1,
			viewY = 1 - (y - CameraView.top) / CameraView.height * 2;
		return lens.computeRay(viewX, viewY, CameraView.aspect, out);
	}

	/** Computes where a point in the world is drawn, in design pixels, so that a UI node can be placed over it.

		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param out  Optional. The vector written to. Created when omitted. Its z is the depth, which is below 0 or above 1 when the
			point is outside the view.
		@return  The point. */
	public function project(x:Float, y:Float, z:Float, ?out:Vector3):Vector3 {
		var lens = CameraView.prepare(this);
		var seen = lens.project(x, y, z, CameraView.aspect, out);
		return seen.set(CameraView.left + (seen.x + 1) / 2 * CameraView.width, CameraView.top + (1 - seen.y) / 2 * CameraView.height, (seen.z + 1) / 2);
	}

	// The layer whose camera this is, set as the layer is created; null for any other camera.
	@:allow(helix.gyre)
	var layer:Null<SceneLayer>;

	// The scene of the layer whose camera this is, or null.
	@:allow(helix.gyre)
	var scene(get, never):Null<Scene>;

	function get_scene():Null<Scene>
		return layer != null ? layer.scene : null;

	// The follow applied after the steps, recorded so the walk applies it again only when update changed what it read: whether it was
	// applied this frame, the target it was applied for, and whether it had placed the camera already; and in followRecord, the
	// camera's transform before it (10 values) and after it (10), and what it read (SceneWalk.FOLLOW_READ). Created by the first follow
	// applied.
	@:allow(helix.gyre)
	var followApplied = false;
	@:allow(helix.gyre)
	var followedTarget:Null<Node3d> = null;
	@:allow(helix.gyre)
	var followedWasFollowing = false;
	@:allow(helix.gyre)
	var followRecord:Null<Array<Float>> = null;

	// Whether the follow has placed the camera since its target was set: its first frame places it at once.
	@:allow(helix.gyre)
	var following = false;

	// The walk's view of the camera as last drawn: its view and projection composed, its projection, and its frustum. Null until the
	// walk computes them.
	@:allow(helix.gyre)
	var drawnViewProjection:Null<Matrix4> = null;
	@:allow(helix.gyre)
	var drawnProjection:Null<Matrix4> = null;
	@:allow(helix.gyre)
	var drawnFrustum:Null<Frustum> = null;

	function set_fieldOfView(value:Float):Float
		return fieldOfView = value > .01 ? (value < 3 ? value : 3) : .01;

	function set_followSmoothing(value:Float):Float
		return followSmoothing = value > 0 ? value : 0;
}
