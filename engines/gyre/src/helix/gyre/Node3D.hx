package helix.gyre;

import helix.math.Matrix4;
import helix.math.Transform3D;
import helix.math.Vector3;

/** Represents a place in a scene's 3D tree: a transform relative to its parent, and the nodes under it.

	A node is drawn while it is in a scene's `root` and visible. Its world transform is its parent's world transform with its own
	applied after it. Every flag on a node reaches the node and every node under it. */
extern class Node3D {
	/** Creates an empty node at the origin, its transform the identity. */
	function new();

	/** Gets or sets the node's name, used by `findChild`. Empty by default. */
	var name:String;

	/** Gets the node's transform relative to its parent: its position, rotation and scale, read and set in place
		(`node.transform.position.set(0, 1, 0)`). */
	var transform(default, null):Transform3D;

	/** Gets or sets a value indicating whether the node and the nodes under it are drawn. True by default. Their animation and
		particles continue while they aren't drawn. */
	var visible:Bool;

	/** Gets or sets a value indicating whether the node and the nodes under it stop while the game is suspended: their animation and
		particles. True by default. A node that continues while suspended, such as a pause menu's 3D preview, sets it to false. */
	var suspendable:Bool;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	var parent(default, null):Node3D;

	/** Gets the nodes under this one, in the order they were added. The array is the node's own, and isn't changed by the caller. */
	var children(default, null):Array<Node3D>;

	/** Adds a node under this one, removing it from its earlier parent.

		@param child  The node to add.
		@return  The child, so a node is created, added and assigned in one line. */
	function add<T:Node3D>(child:T):T;

	/** Removes a node from under this one. A node that isn't a child is ignored.

		@param child  The node to remove. It isn't disposed, and may be added again. */
	function remove(child:Node3D):Void;

	/** Returns the first node under this one with a name, searching the children before their children.

		@param name  The name to look for.
		@return  The node, or null when there isn't one. */
	function findChild(name:String):Node3D;

	/** Computes the node's world transform as a matrix.

		@param out  Optional. The matrix written to; created when omitted.
		@return  The matrix. */
	function computeWorld(?out:Matrix4):Matrix4;

	/** Computes the node's position in the world.

		@param out  Optional. The vector written to; created when omitted.
		@return  The position. */
	function computeWorldPosition(?out:Vector3):Vector3;

	/** Removes the node from its parent and releases it and every node under it. A disposed node isn't used again. A node in a
		scene is disposed with the scene, and this is called only for one removed while the scene plays. */
	function dispose():Void;
}
