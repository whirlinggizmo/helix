package helix.gyre.renderer;

/** The order a node's children are drawn in by their drawn y (`Node2d.sortChildrenByY`): their indices, sorted stably by each child's y
	as drawn this frame, into the node's `childOrder`. Installed by the first `sortChildrenByY` set, so an application that doesn't set it
	doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class YOrder2d extends IndexSort {
	// The sort, created by its installation.
	static var sorter:Null<YOrder2d>;

	// Installs the order.
	static function install():Void
		if (Walk2d.orderChildren == null) {
			sorter = new YOrder2d();
			Walk2d.orderChildren = order;
		}

	// Each child's drawn y, by its index, for the sort in progress.
	final keys:Array<Float> = [];

	function new() {
		super();
	}

	// A node's children's indices written into its childOrder, sorted by their drawn y; children at the same y in their order.
	static function order(node:Node2d):Void {
		var children = node.children;
		var count = children.length;
		var childOrder = node.childOrder;
		if (childOrder == null)
			childOrder = node.childOrder = [];
		var keys = sorter.keys;
		for (i in 0...count) {
			if (i < childOrder.length)
				childOrder[i] = i;
			else
				childOrder.push(i);
			var y = Walk2d.drawn(children[i], Walk2d.fraction)[1];
			if (i < keys.length)
				keys[i] = y;
			else
				keys.push(y);
		}
		sorter.sort(childOrder, 0, count);
	}

	override function before(a:Int, b:Int):Bool
		return keys[a] < keys[b];
}
