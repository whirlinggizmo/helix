package helix.gyre.renderer;

import helix.math.Matrix3;

/** A 2D layer's picking (`SceneLayer2d.pick`): the layer's nodes walked as the screen's pass walks them (`Walk2d.place`), each node's world
	as drawn this frame and the camera's view as drawn, and the place tested against each node that draws, in the node's local units
	(`Node2d.hits`). The topmost node hit is the last one in the walk's order of the largest z index's sum, as the walk's sort by the sums
	is stable. A node that isn't visible, is drawn at an opacity of 0 or isn't pickable is skipped with the nodes under it. Linked by the
	first `SceneLayer2d.pick`, so an application without picking doesn't link it or the kinds' tests. */
@:noCompletion
@:allow(helix.gyre)
class Pick2d {
	// The world matrix of the node at each depth of the walk, composed from its parent's, created as a depth is first reached.
	static final worlds:Array<Matrix3> = [];

	// The place, in the layer's units, and the node hit topmost so far with its z index's sum.
	static var placeX = 0.;
	static var placeY = 0.;
	static var found:Null<Node2d> = null;
	static var foundZ = 0;

	// The topmost node of a layer drawn at a place in design pixels, or null: a layer that isn't drawn (outside an entered scene, or
	// hidden), or a place outside the window's visible area, doesn't have one.
	static function pick(layer:SceneLayer2d, x:Float, y:Float):Null<Node2d> {
		var scene = layer.scene;
		if (scene == null || scene.owner == null || !layer.visible)
			return null;
		Walk2d.computeView(layer.camera);
		if (x < Walk2d.visibleX
			|| x >= Walk2d.visibleX + Walk2d.visibleWidth
			|| y < Walk2d.visibleY
			|| y >= Walk2d.visibleY + Walk2d.visibleHeight)
			return null;
		placeX = Walk2d.toWorldX(x, y);
		placeY = Walk2d.toWorldY(x, y);
		found = null;
		foundZ = 0;
		var root = layer.root;
		if (root.visible)
			visit(root, null, 1, 0, 0);
		var node = found;
		found = null;
		return node;
	}

	// A node visited as the walk places it: its world as drawn, its opacity and its z index's sum, tested when it draws and its sum is at
	// least the topmost's, then its visible children, in their order or by their drawn y.
	static function visit(node:Node2d, parent:Null<Matrix3>, opacity:Float, z:Int, depth:Int):Void {
		if (!node.pickable)
			return;
		var shown = opacity * node.opacity;
		if (shown <= 0)
			return;
		var sum = z + node.zIndex;
		if (depth >= worlds.length)
			worlds.push(new Matrix3());
		var world = Walk2d.toMatrix(Walk2d.drawn(node, Walk2d.fraction), worlds[depth]);
		if (parent != null)
			Matrix3.compose(world, parent, world);
		if (node.drawsQuad && (found == null || sum >= foundZ) && hitsAt(node, world)) {
			found = node;
			foundZ = sum;
		}
		var children = node.children;
		var childCount = children.length;
		if (node.sortChildrenByY && childCount > 1 && Walk2d.orderChildren != null) {
			Walk2d.orderChildren(node);
			var childOrder = node.childOrder;
			for (k in 0...childCount) {
				var child = children[childOrder[k]];
				if (child.visible)
					visit(child, world, shown, sum, depth + 1);
			}
			return;
		}
		for (child in children)
			if (child.visible)
				visit(child, world, shown, sum, depth + 1);
	}

	// Whether the place, converted into a node's local units through the inverse of its world, is within what the node draws. A world
	// that scales to 0 doesn't draw anything.
	static function hitsAt(node:Node2d, world:Matrix3):Bool {
		var a = world.a, b = world.b, c = world.c, d = world.d;
		var determinant = a * d - b * c;
		if (determinant == 0)
			return false;
		var dx = placeX - world.tx, dy = placeY - world.ty;
		return node.hits((d * dx - c * dy) / determinant, (a * dy - b * dx) / determinant);
	}

	// Whether a place is within a rectangle from left, top to right, bottom: its left and top edges within it, its right and bottom
	// edges outside, as a UI node's.
	static inline function within(x:Float, y:Float, left:Float, top:Float, right:Float, bottom:Float):Bool
		return x >= left && x < right && y >= top && y < bottom;

	// Whether a place is within a triangle, its edges included, its corners in either order. A triangle of 0 area doesn't contain any.
	static function inTriangle(x:Float, y:Float, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float):Bool {
		var area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
		if (area == 0)
			return false;
		var first = (bx - ax) * (y - ay) - (by - ay) * (x - ax);
		var second = (cx - bx) * (y - by) - (cy - by) * (x - bx);
		var third = (ax - cx) * (y - cy) - (ay - cy) * (x - cx);
		return area > 0 ? first >= 0 && second >= 0 && third >= 0 : first <= 0 && second <= 0 && third <= 0;
	}

	// Whether a place is within a quad, its four corners in order around it, as the GPU fills it: the triangle of its first three corners
	// or the triangle of its first, third and fourth.
	static inline function inQuad(x:Float, y:Float, ax:Float, ay:Float, bx:Float, by:Float, cx:Float, cy:Float, dx:Float, dy:Float):Bool
		return inTriangle(x, y, ax, ay, bx, by, cx, cy) || inTriangle(x, y, ax, ay, cx, cy, dx, dy);
}
