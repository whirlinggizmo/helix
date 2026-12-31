package helix.gyre.renderer;

/** The order a scene's UI is drawn in by its nodes' z indices' sums (`UiNode.zIndex`): the nodes placed and listed in the tree's order,
	then sorted stably by their sums, so nodes of equal sums retain the tree's order. They are sorted only when a sum isn't 0. Installed by
	the first `zIndex` set, so an application that doesn't set it doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class UiOrder extends IndexSort {
	// The order, created by its installation.
	static var order:Null<UiOrder>;

	// Installs the order.
	static function install():Void
		if (UiPass.drawOrdered == null) {
			order = new UiOrder();
			UiPass.drawOrdered = draw;
		}

	// The nodes drawn this frame, in the tree's order, and their indices in the order they are drawn.
	final nodes:Array<UiNode> = [];
	final indices:Array<Int> = [];
	var count = 0;
	// Whether a node listed has a sum other than 0.
	var sorted = false;

	function new() {
		super();
	}

	// A placed root's visible nodes placed and drawn.
	static function draw(root:UiNode, renderer:Renderer):Void
		order.drawAll(root, renderer);

	function drawAll(root:UiNode, renderer:Renderer):Void {
		count = 0;
		sorted = false;
		list(root, root.opacity, root.zIndex);
		// A node drawn last frame and not in this one isn't retained.
		while (nodes.length > count)
			nodes.pop();
		if (sorted)
			sort(indices, 0, count);
		for (i in 0...count) {
			var node = nodes[indices[i]];
			node.draw(renderer, node.drawnOpacity);
		}
	}

	// A node's visible children placed in its rectangle and listed, each before its own children.
	function list(node:UiNode, opacity:Float, z:Int):Void {
		for (child in node.children) {
			if (!child.visible)
				continue;
			child.place(node.laidLeft, node.laidTop, node.laidWidth, node.laidHeight);
			var shown = opacity * child.opacity;
			if (shown <= 0)
				continue;
			var sum = z + child.zIndex;
			child.drawnOpacity = shown;
			child.drawnZ = sum;
			if (sum != 0)
				sorted = true;
			if (count < nodes.length)
				nodes[count] = child;
			else
				nodes.push(child);
			if (count < indices.length)
				indices[count] = count;
			else
				indices.push(count);
			count++;
			if (child.children.length > 0)
				list(child, shown, sum);
		}
	}

	override function before(a:Int, b:Int):Bool
		return nodes[a].drawnZ < nodes[b].drawnZ;
}
