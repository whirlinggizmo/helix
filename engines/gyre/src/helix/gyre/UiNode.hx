package helix.gyre;

import helix.geometry.Aabb2d;

/** Represents a rectangle in a scene's UI, placed relative to a point of its parent, and the UI nodes under it.

	The root's rectangle is the visible part of the design size, so a node anchored to a corner remains at that corner of the window.
	Sizes and offsets are in design pixels, and are scaled to the window with the design size. Children are drawn after their parent,
	in the order they were added, unless `zIndex` orders them. A node that isn't visible doesn't receive input. */
@:allow(helix.gyre)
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

	/** Gets or sets the node's z index, which is added to its parent's. 0 by default.

		A node is drawn over every node of the scene's UI whose sum is smaller, whatever their places in the tree, and nodes with equal sums
		are drawn in the tree's order. Where buttons and sliders overlap, a pointer presses the one drawn last. */
	public var zIndex(default, set):Int = 0;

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
	public function computeRectangle(?out:Aabb2d):Aabb2d {
		if (out == null)
			out = new Aabb2d();
		layOut();
		return out.set(laidLeft, laidTop, laidLeft + laidWidth, laidTop + laidHeight);
	}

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

	function get_hovered():Bool {
		var top:UiNode = this;
		var shown = visible && !disposed;
		while (top.parent != null) {
			top = top.parent;
			shown = shown && top.visible;
		}
		if (!shown || top.scene == null || top.scene.owner == null)
			return false;
		var pointer = top.scene.owner.usePointer();
		layOut();
		return pointer.isOver(laidLeft, laidTop, laidLeft + laidWidth, laidTop + laidHeight);
	}

	function set_opacity(value:Float):Float
		return opacity = value > 0 ? (value < 1 ? value : 1) : 0;

	// The first zIndex set links the sort by z.
	function set_zIndex(value:Int):Int {
		helix.gyre.renderer.UiOrder.install();
		return zIndex = value;
	}

	override function disposeTree():Void {
		if (parent != null)
			parent.remove(this);
		for (child in children.copy()) {
			child.parent = null;
			child.dispose();
		}
		children.resize(0);
	}

	// The scene whose `ui` this node is, set on a scene's root alone.
	var scene:Null<Scene> = null;
	// The node itself as one that displays a model, set by UiModel3d. Without an initial value, so an application without one doesn't set it.
	var shownModel:Null<UiModel3d>;
	// Where the node was last placed, in design pixels from the design size's top left: its left and top edges and its size.
	var laidLeft = 0.;
	var laidTop = 0.;
	var laidWidth = 0.;
	var laidHeight = 0.;
	// The node's z index's sum, set as the UI's order or its input last walked to it, and its opacity's product, set by the UI's order.
	var drawnZ = 0;
	var drawnOpacity = 1.;

	// The node placed from the top of its tree down to it.
	function layOut():Void {
		if (parent == null) {
			placeTop();
			return;
		}
		parent.layOut();
		place(parent.laidLeft, parent.laidTop, parent.laidWidth, parent.laidHeight);
	}

	// The top of a tree placed: a scene's UI over the visible part of the design size, another tree's top at its own offset and size.
	function placeTop():Void {
		if (scene != null && scene.owner != null) {
			var window = scene.owner.window;
			laidLeft = window.visibleX;
			laidTop = window.visibleY;
			laidWidth = window.visibleWidth;
			laidHeight = window.visibleHeight;
			return;
		}
		laidLeft = x;
		laidTop = y;
		laidWidth = width;
		laidHeight = height;
	}

	// The node placed in its parent's rectangle, in design pixels: a stretched size set from the parent's less the offset on each side,
	// then the node's anchor matched to the same point of the parent's, and its offset added.
	function place(left:Float, top:Float, parentWidth:Float, parentHeight:Float):Void {
		prepare();
		// The usual node: its offset from its parent's top left.
		if (anchor == TopLeft && stretch == None) {
			laidLeft = left + x;
			laidTop = top + y;
			laidWidth = width;
			laidHeight = height;
			return;
		}
		if (stretch == Width || stretch == Both) {
			width = Math.max(0, parentWidth - 2 * x);
			laidLeft = left + x;
		} else
			laidLeft = left + (parentWidth - width) * across(anchor) + x;
		if (stretch == Height || stretch == Both) {
			height = Math.max(0, parentHeight - 2 * y);
			laidTop = top + y;
		} else
			laidTop = top + (parentHeight - height) * down(anchor) + y;
		laidWidth = width;
		laidHeight = height;
	}

	// What a kind sets before it is placed: an image's size once it is ready, a label's from its text.
	function prepare():Void {}

	// The kinds of control the UI's input reads: not a control, a button or a slider (which the focus reaches), and a stick.
	static inline final NOT_CONTROL = 0;
	static inline final FOCUSABLE_CONTROL = 1;
	static inline final STICK_CONTROL = 2;

	// What kind of control the node is, set by a control's constructor.
	var controlKind = NOT_CONTROL;
	// Whether the pointer is over the control this frame, set by the UI's input.
	var pointerOver = false;
	// The pointer down on the control: the mouse (-1), a finger's id, or -2 while a pointer isn't down on it.
	var grabbedBy = -2;
	// The control the focus is on, on the top node of a tree; null when the focus isn't on any.
	var focusedNode:Null<UiNode> = null;

	// Whether a pointer over the node isn't over the play behind it, for a node that isn't a control: a panel.
	function coversPlay():Bool
		return false;

	// Whether the focus reaches the control now: a button or slider that is enabled, and a button that is focusable.
	function canFocus():Bool
		return false;

	// Whether a pointer can press the control now: an enabled button or slider.
	function canPress():Bool
		return true;

	// A pointer pressed on the control, at a place in design pixels.
	function pointerPress(x:Float, y:Float):Void {}

	// The pointer down on the control, at a place in design pixels, each frame until it lifts.
	function pointerDrag(x:Float, y:Float):Void {}

	// The pointer lifted, over the control or not, or released as the control left the tree or can't be pressed (over false).
	function pointerRelease(over:Bool):Void {}

	// Moves a focused slider's value by its step in a direction across, -1 or 1. Returns whether the control used the direction.
	function stepFocused(direction:Int):Bool
		return false;

	// The focused control pressed by "ui-press".
	function activate():Void {}

	// Sets the control's actions for this frame through the UI's device, bound to the application's actions at its first frame;
	// pressDown is whether "ui-press" is down while the focus is on it.
	function updateActions(device:UiActions, actions:helix.services.input.Actions, pressDown:Bool):Void {}

	// A skin's image used in place of another's, for a node's skin property.
	static function useSkin(old:Null<UiSkin>, value:Null<UiSkin>):Void {
		if (value != null)
			Resources.beginObjectUse(value.imageHandle);
		if (old != null)
			Resources.endObjectUse(old.imageHandle);
	}

	// The top node of the node's tree.
	function topNode():UiNode {
		var top = this;
		while (top.parent != null)
			top = top.parent;
		return top;
	}

	// Draws the node's own rectangle, its alpha multiplied by opacity, at the place `place` set. A node of each kind that draws overrides
	// it.
	function draw(renderer:helix.gyre.renderer.Renderer, opacity:Float):Void {}

	// How far across its parent an anchor is: 0 at the left, 0.5 in the middle, 1 at the right.
	static function across(anchor:UiAnchor):Float
		return switch anchor {
			case TopLeft | Left | BottomLeft: 0;
			case Top | Center | Bottom: .5;
			case TopRight | Right | BottomRight: 1;
		}

	// How far down its parent an anchor is: 0 at the top, 0.5 in the middle, 1 at the bottom.
	static function down(anchor:UiAnchor):Float
		return switch anchor {
			case TopLeft | Top | TopRight: 0;
			case Left | Center | Right: .5;
			case BottomLeft | Bottom | BottomRight: 1;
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
