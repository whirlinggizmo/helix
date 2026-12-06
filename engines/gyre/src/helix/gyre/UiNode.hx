package helix.gyre;

import helix.geometry.Aabb2d;

/** Represents a rectangle in a scene's UI, placed relative to a point of its parent, and the UI nodes under it.

	The root's rectangle is the visible part of the design size, so a node anchored to a corner remains at that corner of the window.
	Sizes and offsets are in design pixels, and are scaled to the window with the design size. Children are drawn after their parent,
	in the order they were added. A node that isn't visible doesn't receive input. */
extern class UiNode extends Node {
	/** Creates an empty node: anchored `TopLeft`, at an offset of 0, 0, with a size of 0 by 0. */
	function new();

	/** Gets or sets which point of the node is placed at the same point of its parent. `TopLeft` by default. */
	var anchor:UiAnchor;

	/** Gets or sets which of the node's sizes follow its parent's, so a shade, a bar or a touch area spans the window. `None` by
		default. A stretched size is set each frame, and its offset is the margin on each side. */
	var stretch:UiStretch;

	/** Gets or sets the node's offset from its anchor, in design pixels, positive to the right. */
	var x:Float;

	/** Gets or sets the node's offset from its anchor, in design pixels, positive downward. */
	var y:Float;

	/** Gets or sets the node's width, in design pixels. It is set each frame while `stretch` spans the width. */
	var width:Float;

	/** Gets or sets the node's height, in design pixels. It is set each frame while `stretch` spans the height. */
	var height:Float;

	/** Gets or sets how opaque the node and the nodes under it are, from 0 to 1, clamped. 1 by default. */
	var opacity:Float;

	/** Gets the node's parent, or null when the node isn't in a tree. */
	var parent(default, null):UiNode;

	/** Gets the nodes under this one, in the order they are drawn. The array is the node's own. It is changed only through `add` and
		`remove`. */
	var children(default, null):Array<UiNode>;

	/** Gets a value indicating whether a pointer or a finger is over the node this frame. */
	var hovered(get, never):Bool;

	/** Sets the node's offset from its anchor and its size at once.

		@param x  The offset to the right, in design pixels.
		@param y  The offset downward, in design pixels.
		@param width  The width, in design pixels.
		@param height  The height, in design pixels. */
	function setRectangle(x:Float, y:Float, width:Float, height:Float):Void;

	/** Computes the node's rectangle on the screen, after its anchor and the anchors of its parents are applied.

		@param out  Optional. The rectangle written to. Created when omitted.
		@return  The rectangle, in design pixels from the design size's top left. */
	function computeRectangle(?out:Aabb2d):Aabb2d;

	/** Adds a node under this one. A node that already has a parent is removed from that parent first.

		@param child  The node to add.
		@return  The child. */
	function add<T:UiNode>(child:T):T;

	/** Removes a node from under this one. A node that isn't a child is ignored.

		@param child  The node to remove. It isn't disposed. */
	function remove(child:UiNode):Void;
}
