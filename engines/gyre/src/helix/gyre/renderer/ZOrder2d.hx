package helix.gyre.renderer;

/** The order a 2D layer's sprites are drawn in by their z indices' sums (`Node2d.zIndex`): their indices, sorted stably by the sums the
	walk read, so sprites of equal sums retain the tree's order. Applied by the walk only when a sum isn't 0. Installed by the first
	`zIndex` set, so an application that doesn't set it doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class ZOrder2d extends IndexSort {
	// The sort, created by its installation.
	static var sorter:Null<ZOrder2d>;

	// Installs the order.
	static function install():Void
		if (Walk2d.sortDrawn == null) {
			sorter = new ZOrder2d();
			Walk2d.sortDrawn = order;
		}

	// The sprites of the sort in progress.
	var nodes:Array<Node2d> = [];

	function new() {
		super();
	}

	// A layer's sprites' order sorted by their sums.
	static function order(layer:SceneLayer2d):Void {
		sorter.nodes = layer.drawnNodes;
		sorter.sort(layer.drawnOrder, 0, layer.drawnCount);
	}

	override function before(a:Int, b:Int):Bool
		return nodes[a].drawnZ < nodes[b].drawnZ;
}
