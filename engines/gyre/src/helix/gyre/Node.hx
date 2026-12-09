package helix.gyre;

import helix.log.Log;

/** Represents what every node shares, in a 3D tree (`Node3d`), a 2D tree (`Node2d`) or in the UI (`UiNode`): a name, a flag, a parent and
	children.

	A node doesn't have a transform. `Node3d`, `Node2d` and `UiNode` each add their own, and each accepts children of its own kind only. A node
	is the application's own object: it isn't shared, and it is released with `dispose`. The resources it uses, such as a mesh or an
	image, are shared. Every flag on a node applies to the node and to every node under it. */
class Node {
	/** Gets or sets the node's name, which is matched by `findChild` and `findChildren`. Empty by default. */
	public var name:String = "";

	/** Gets or sets a value indicating whether the node and the nodes under it are drawn. True by default. Their animation and
		particles continue while they aren't drawn. */
	public var visible:Bool = true;

	/** Removes the node from its parent and releases it and every node under it. The resources they used are released once another
		object doesn't use them. A disposed node can't be used again: a call on one is refused and logged. A node in a scene is
		disposed with the scene, so this is called only for a node removed while the scene plays. */
	public function dispose():Void {
		if (refused("dispose"))
			return;
		disposeTree();
		disposed = true;
	}

	// Whether the node was disposed.
	@:allow(helix.gyre)
	var disposed = false;

	function new() {}

	// Removes the node from its parent and disposes its children: each kind's own tree.
	function disposeTree():Void {}

	// Whether a call on a disposed node is refused, logged when it is.
	function refused(call:String):Bool {
		if (!disposed)
			return false;
		Log.error('$call on a disposed node${name == "" ? "" : ' ($name)'} is refused', "gyre");
		return true;
	}
}
