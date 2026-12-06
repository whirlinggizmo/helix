package helix.gyre;

import helix.geometry.Aabb3d;
import helix.math.Matrix4;
import helix.math.Transform3d;
import helix.math.Vector3;

/** Represents a place in a scene's 3D tree: a transform relative to its parent, and the 3D nodes under it.

	A node is drawn while it is in a scene's `root` and visible. Its world transform is its own transform applied after its parent's
	world transform.

	A transform changed in `Scene.fixedUpdate` is drawn interpolated between its last two steps, so a node moves smoothly at any
	frame rate. One changed in `enter` or `update` is drawn as it is. A node added to a tree, or moved with `resetInterpolation`, is
	drawn at its new place without passing through the places between. */
extern class Node3d extends Node {
	/** Creates an empty node at the origin, with an identity transform. */
	function new();

	/** Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place
		(`node.transform.position.set(0, 1, 0)`). */
	var transform(default, null):Transform3d;

	/** Draws the node at its transform from the next frame, without interpolating from where it was drawn, for a node placed
		elsewhere at once, such as a pooled enemy spawned again. The nodes under it are drawn at their new places too. */
	function resetInterpolation():Void;

	/** Gets or sets a value indicating whether the animation and particles of the node and the nodes under it are stopped while the
		application is suspended. True by default. It is set to false on a node that continues while suspended, such as a pause
		menu's 3D preview. */
	var suspendable:Bool;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	var parent(default, null):Node3d;

	/** Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add`
		and `remove`. */
	var children(default, null):Array<Node3d>;

	/** Adds a node under this one. A node that already has a parent is removed from that parent first.

		@param child  The node to add.
		@return  The child, so that a node is created, added and assigned in one line. */
	function add<T:Node3d>(child:T):T;

	/** Removes a node from under this one. A node that isn't a child is ignored.

		@param child  The node to remove. It isn't disposed, and may be added again. */
	function remove(child:Node3d):Void;

	/** Returns the first node under this one that has the provided name. The children are searched before their own children.

		@param name  The name to locate.
		@return  The node, or null when there isn't one. */
	function findChild(name:String):Node3d;

	/** Returns every node under this one that has the provided name, at any depth.

		@param name  The name to locate.
		@param out  Optional. The array written to. It is emptied first. Created when omitted.
		@return  The array, empty when there aren't any. */
	function findChildren(name:String, ?out:Array<Node3d>):Array<Node3d>;

	/** Computes the node's world transform as a matrix.

		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix. */
	function computeWorld(?out:Matrix4):Matrix4;

	/** Computes the node's position in the world.

		@param out  Optional. The vector written to. Created when omitted.
		@return  The position, in world units. */
	function computeWorldPosition(?out:Vector3):Vector3;

	/** Computes the box in the world that contains everything drawn by the node and the nodes under it.

		@param out  Optional. The box written to. Created when omitted.
		@return  The box, or null when they don't draw anything. In that case the out is unchanged. */
	function computeBounds(?out:Aabb3d):Aabb3d;
}
