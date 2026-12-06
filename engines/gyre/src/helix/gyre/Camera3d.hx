package helix.gyre;

import helix.geometry.Ray3d;
import helix.math.Vector3;

/** Represents the point of view a scene's 3D nodes are drawn from. A scene has one, `Scene.camera`.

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

		@param target  The node to follow, or null to stop following.
		@param offsetX  The camera's offset from the node on x, in world units.
		@param offsetY  The offset on y.
		@param offsetZ  The offset on z. */
	public function follow(target:Node3d, offsetX:Float, offsetY:Float, offsetZ:Float):Void
		throw Unbuilt.member("Camera3d.follow");

	/** Returns whether a point in the world is in the camera's view.

		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param margin  Optional. A point this far outside the view is still counted as in view, in world units. 0 by default. */
	public function isInView(x:Float, y:Float, z:Float, margin:Float = 0):Bool
		throw Unbuilt.member("Camera3d.isInView");

	/** Computes the ray from the camera through a point of the design size, for picking.

		@param x  The point's x, in design pixels.
		@param y  The point's y, in design pixels.
		@param out  Optional. The ray written to. Created when omitted.
		@return  The ray. */
	public function computeRay(x:Float, y:Float, ?out:Ray3d):Ray3d
		throw Unbuilt.member("Camera3d.computeRay");

	/** Computes where a point in the world is drawn, in design pixels, so that a UI node can be placed over it.

		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param out  Optional. The vector written to. Created when omitted. Its z is the depth, which is below 0 or above 1 when the
			point is outside the view.
		@return  The point. */
	public function project(x:Float, y:Float, z:Float, ?out:Vector3):Vector3
		throw Unbuilt.member("Camera3d.project");

	function set_fieldOfView(value:Float):Float
		return fieldOfView = value > .01 ? (value < 3 ? value : 3) : .01;

	function set_followSmoothing(value:Float):Float
		return followSmoothing = value > 0 ? value : 0;
}
