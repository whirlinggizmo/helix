package helix.gyre;

import helix.geometry.Aabb3D;
import helix.math.Matrix4;
import helix.math.Transform3D;
import helix.math.Vector3;

/** Represents a place in a scene's 3D tree: a transform relative to its parent, and the nodes under it.

	A node is drawn while it is in a scene's `root` and visible. Its world transform is its parent's world transform with its own
	applied after. Every flag on a node applies to the node and to every node under it. */
extern class Node3D {
	/** Creates an empty node at the origin, its transform the identity. */
	function new();

	/** Gets or sets the node's name, which `findChild` and `findChildren` compare. Empty by default. */
	var name:String;

	/** Gets the node's transform relative to its parent: its position, rotation and scale. They are read and set in place
		(`node.transform.position.set(0, 1, 0)`). */
	var transform(default, null):Transform3D;

	/** Gets or sets a value indicating whether the node and the nodes under it are drawn. True by default. Their animation and
		particles continue while they aren't drawn. */
	var visible:Bool;

	/** Gets or sets a value indicating whether the animation and particles of the node and the nodes under it are stopped while the
		application is suspended. True by default. It is set to false on a node that continues while suspended, such as a pause
		menu's 3D preview. */
	var suspendable:Bool;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	var parent(default, null):Node3D;

	/** Gets the nodes under this one, in the order they were added. The array is the node's own. It is changed only through `add`
		and `remove`. */
	var children(default, null):Array<Node3D>;

	/** Adds a node under this one, after it is removed from its earlier parent.

		@param child  The node to add.
		@return  The child, so that a node is created, added and assigned in one line. */
	function add<T:Node3D>(child:T):T;

	/** Removes a node from under this one. A node that isn't a child is ignored.

		@param child  The node to remove. It isn't disposed, and may be added again. */
	function remove(child:Node3D):Void;

	/** Returns the first node under this one with a name. The children are searched before their own children.

		@param name  The name to locate.
		@return  The node, or null when there isn't one. */
	function findChild(name:String):Node3D;

	/** Returns every node under this one with a name, at any depth.

		@param name  The name to locate.
		@param out  Optional. The array the nodes are appended to, after it is emptied. Created when omitted.
		@return  The array, empty when there aren't any. */
	function findChildren(name:String, ?out:Array<Node3D>):Array<Node3D>;

	/** Computes the node's world transform as a matrix.

		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix. */
	function computeWorld(?out:Matrix4):Matrix4;

	/** Computes the node's position in the world.

		@param out  Optional. The vector written to. Created when omitted.
		@return  The position, in world units. */
	function computeWorldPosition(?out:Vector3):Vector3;

	/** Computes the box in the world that contains what the node and the nodes under it draw.

		@param out  Optional. The box written to. Created when omitted.
		@return  The box, or null when they don't draw anything. The out is unchanged then. */
	function computeBounds(?out:Aabb3D):Aabb3D;

	/** Removes the node from its parent and releases it and every node under it. A disposed node isn't used again. A node in a
		scene is disposed with the scene, so this is called only for a node removed while the scene plays. */
	function dispose():Void;
}
