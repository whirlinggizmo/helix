package helix.gyre;

import helix.geometry.Aabb2d;

/** Represents a rectangle in a scene's UI, placed relative to a point of its parent, and the UI nodes under it.

	The root's rectangle is the visible part of the design size, so a node anchored to a corner remains at that corner of the window.
	Sizes and offsets are in design pixels, and are scaled to the window with the design size. Children are drawn after their parent,
	in the order they were added. A node that isn't visible doesn't receive input. */
class UiNode extends Node {
	/** Creates an empty node: anchored `TopLeft`, at an offset of 0, 0, with a size of 0 by 0. */
	public function new() {
		super();
	}

	/** Gets or sets which point of the node is placed at the same point of its parent. `TopLeft` by default. */
	public var anchor:UiAnchor = TopLeft;

	/** Gets or sets which of the node's sizes follow its parent's, so a shade, a bar or a touch area spans the window. `None` by
		default. A stretched size is set each frame, and its offset is the margin on each side. */
	public var stretch:UiStretch = None;

	/** Gets or sets the node's offset from its anchor, in design pixels, positive to the right. */
	public var x:Float = 0;

	/** Gets or sets the node's offset from its anchor, in design pixels, positive downward. */
	public var y:Float = 0;

	/** Gets or sets the node's width, in design pixels. It is set each frame while `stretch` spans the width. */
	public var width:Float = 0;

	/** Gets or sets the node's height, in design pixels. It is set each frame while `stretch` spans the height. */
	public var height:Float = 0;

	/** Gets or sets how opaque the node and the nodes under it are, from 0 to 1, clamped. 1 by default. */
	public var opacity(default, set):Float = 1;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	public var parent(default, null):UiNode = null;

	/** Gets the nodes under this one, in the order they are drawn. The array is the node's own. It is changed only through `add` and
		`remove`. */
	public var children(default, null):Array<UiNode> = [];

	/** Gets a value indicating whether a pointer or a finger is over the node this frame. */
	public var hovered(get, never):Bool;

	/** Sets the node's offset from its anchor and its size at once.

		@param x  The offset to the right, in design pixels.
		@param y  The offset downward, in design pixels.
		@param width  The width, in design pixels.
		@param height  The height, in design pixels. */
	public function setRectangle(x:Float, y:Float, width:Float, height:Float):Void {
		this.x = x;
		this.y = y;
		this.width = width;
		this.height = height;
	}

	/** Computes the node's rectangle on the screen, after its anchor and the anchors of its parents are applied.

		@param out  Optional. The rectangle written to. Created when omitted.
		@return  The rectangle, in design pixels from the design size's top left. */
	public function computeRectangle(?out:Aabb2d):Aabb2d
		throw Unbuilt.member("UiNode.computeRectangle");

	/** Adds a node under this one. A node that already has a parent is removed from that parent first.

		@param child  The node to add.
		@return  The child. */
	public function add<T:UiNode>(child:T):T {
		if (refused("add") || child.refused("add"))
			return child;
		if ((child : UiNode) == this || child.isAbove(this))
			throw 'a node can\'t be added under itself';
		if (child.parent != null)
			child.parent.remove(child);
		child.parent = this;
		children.push(child);
		return child;
	}

	/** Removes a node from under this one. A node that isn't a child is ignored.

		@param child  The node to remove. It isn't disposed. */
	public function remove(child:UiNode):Void {
		if (refused("remove"))
			return;
		if (child == null || child.parent != this)
			return;
		children.remove(child);
		child.parent = null;
	}

	function get_hovered():Bool
		throw Unbuilt.member("UiNode.hovered");

	function set_opacity(value:Float):Float
		return opacity = value > 0 ? (value < 1 ? value : 1) : 0;

	override function disposeTree():Void {
		if (parent != null)
			parent.remove(this);
		for (child in children.copy()) {
			child.parent = null;
			child.dispose();
		}
		children.resize(0);
	}

	// Whether this node is above another, at any depth.
	function isAbove(node:UiNode):Bool {
		var above = node.parent;
		while (above != null) {
			if (above == this)
				return true;
			above = above.parent;
		}
		return false;
	}
}
