package helix.gyre;

import helix.geometry.Ray3D;
import helix.math.Vector3;

/** Represents the point of view a scene's 3D nodes are drawn from. A scene has one, `Scene.camera`.

	The view's aspect follows the window. The vertical field of view is retained when the window is resized, so the same height of the
	world is framed at every size. */
extern class CameraNode3D extends Node3D {
	/** Gets or sets the vertical field of view, in radians, from 0.01 to 3, clamped. π/4 by default. */
	var fieldOfView:Float;

	/** Gets or sets the nearest distance drawn, in world units. 0.1 by default. */
	var near:Float;

	/** Gets or sets the farthest distance drawn, in world units. 1000 by default. */
	var far:Float;

	/** Gets the node followed, or null. */
	var target(default, null):Node3D;

	/** Follows a node: each frame the camera is moved toward the node's drawn position plus an offset, and turned to look at the
		node. The drawn position is used, so a node moved in fixed steps is followed without a judder.

		@param target  The node to follow, or null to stop following.
		@param offsetX  The camera's offset from the node on x, in world units.
		@param offsetY  The offset on y.
		@param offsetZ  The offset on z.
		@param smoothing  Optional. How many seconds the camera spends closing most of the distance; 0 moves it at once. 0.15 by
			default. */
	function follow(target:Node3D, offsetX:Float, offsetY:Float, offsetZ:Float, smoothing:Float = 0.15):Void;

	/** Returns whether a point in the world is in the camera's view.

		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param margin  Optional. How far outside the view a point may be and still count as in it, in world units. 0 by default. */
	function isInView(x:Float, y:Float, z:Float, margin:Float = 0):Bool;

	/** Computes the ray from the camera through a point in the design size, for picking.

		@param x  The point's x, in design pixels.
		@param y  The point's y, in design pixels.
		@param out  Optional. The ray written to; created when omitted.
		@return  The ray. */
	function computeRay(x:Float, y:Float, ?out:Ray3D):Ray3D;

	/** Computes where a point in the world is drawn, in design pixels, so a UI node can be placed over it.

		@param x  The point's x, in world units.
		@param y  The point's y.
		@param z  The point's z.
		@param out  Optional. The vector written to; created when omitted. Its z is the depth, below 0 or above 1 when the point is
			outside the view.
		@return  The point. */
	function project(x:Float, y:Float, z:Float, ?out:Vector3):Vector3;
}
