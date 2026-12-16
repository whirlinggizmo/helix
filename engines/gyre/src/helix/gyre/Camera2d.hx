package helix.gyre;

import helix.gyre.renderer.Walk2d;
import helix.math.Random;
import helix.math.Vector2;

/** Represents the view a 2D layer's nodes are drawn through. A layer has one, `SceneLayer2d.camera`.

	The camera's position is the middle of the view, in the layer's units, and its rotation turns the view: the layer is drawn turned
	the other way. Its scale is ignored, and `zoom` sizes what it displays. The view is the window's visible area, so a larger window displays
	more of the layer at the same zoom.

	A new layer's camera is placed so the layer's origin is the window's top left corner: its position is half the visible area's size,
	and a node at 100, 80 is drawn where a `UiImage` at 100, 80 is. A camera whose position the application doesn't change follows the
	window's size, so the origin remains at the top left corner after a resize. Once the application moves the camera, or calls `follow`
	or `fit`, the camera stays where it is set. */
class Camera2d extends Node2d {
	/** Creates a camera at the origin, at a zoom of 1. A layer's camera is created with the layer. */
	public function new() {
		super();
	}

	/** Gets or sets how many design pixels one unit is drawn as, from 0.01 to 100, clamped. 1 by default. 2 draws everything twice as
		large, about the view's middle. */
	public var zoom(default, set):Float = 1;

	/** Gets the node followed, or null when the camera isn't following one. */
	@:allow(helix.gyre)
	public var target(default, null):Node2d = null;

	/** Gets the offset of the view's middle from the node followed, in the layer's units. It is read and set in place
		(`camera.followOffset.set(0, -40)`). */
	public var followOffset(default, null):Vector2 = new Vector2();

	/** Gets or sets how many seconds the camera requires to cover most of the distance to the followed node. 0.15 by default. At 0 the
		camera is moved at once. A negative value is clamped to 0. */
	public var followSmoothing(default, set):Float = 0.15;

	/** Follows a node. Each frame the camera is moved toward the node's drawn position plus `followOffset`, so a node moved in fixed
		steps is followed without a judder.

		The camera is moved after the fixed steps and before `update`, so `isInView` and `SceneLayer2d.computeWindowPoint` in `update` read the
		camera of this frame. When `update` moves the node or the camera, the move is computed again before the frame is drawn, once a
		frame.

		The first frame after a new target is set places the camera at once. The camera moves by the game's seconds, so it stays while
		the scene is paused, unless its `processMode` is `Always`. A disposed target ends the follow. The dead zone (`setDeadZone`) and
		the bounds (`setBounds`) apply to the follow.

		@param target  The node to follow, or null to stop following.
		@param offsetX  The view's middle's offset from the node on x, in the layer's units.
		@param offsetY  The offset on y. */
	public function follow(target:Node2d, offsetX:Float, offsetY:Float):Void {
		if (refused("follow"))
			return;
		if (target != this.target)
			following = false;
		this.target = target;
		followOffset.set(offsetX, offsetY);
		windowPlaced = false;
		if (target != null)
			helix.gyre.renderer.Follow2d.install();
	}

	/** Sets the dead zone: the camera doesn't move while its target stays within this box around the view's middle, and moves to
		place the target at its edge once the target leaves it. A box of 0 by 0, the default, places the target at the view's middle.

		@param width  The box's width, in the layer's units. A negative value is clamped to 0.
		@param height  The box's height, in the layer's units. */
	public function setDeadZone(width:Float, height:Float):Void {
		if (refused("setDeadZone"))
			return;
		deadZoneWidth = width > 0 ? width : 0;
		deadZoneHeight = height > 0 ? height : 0;
	}

	/** Sets the bounds the view stays inside, for a map's edges. The view's middle is moved as little as confines the view to them,
		whether the camera follows a node or the application places it. A view wider or taller than the bounds is centred on them on
		that axis. The view's turn is ignored: the view's box at the camera's zoom is confined to them.

		@param left  The bounds' left, in the layer's units.
		@param top  The bounds' top.
		@param right  The bounds' right. A value less than `left` is read as `left`.
		@param bottom  The bounds' bottom. A value less than `top` is read as `top`. */
	public function setBounds(left:Float, top:Float, right:Float, bottom:Float):Void {
		if (refused("setBounds"))
			return;
		bounded = true;
		boundsLeft = left;
		boundsTop = top;
		boundsRight = right > left ? right : left;
		boundsBottom = bottom > top ? bottom : top;
	}

	/** Removes the bounds `setBounds` set. The view then moves anywhere. */
	public function clearBounds():Void {
		if (!refused("clearBounds"))
			bounded = false;
	}

	/** Displays a box of the layer whole and in the view's middle, whatever the window's shape. It sets the camera's position to the box's
		middle and `zoom` to the largest at which the box fits the window's visible area, so the window's longer side displays more of the
		layer.

		The visible area is read now. After the window is resized (`Window.resized`), the box is shown whole again by calling this again.
		The camera of a layer that isn't in an entered scene's fits the box into a view of 1 by 1 design pixels.

		@param left  The box's left, in the layer's units.
		@param top  The box's top.
		@param width  The box's width. A box of 0 or less across or down leaves the zoom unchanged.
		@param height  The box's height. */
	public function fit(left:Float, top:Float, width:Float, height:Float):Void {
		if (refused("fit"))
			return;
		windowPlaced = false;
		Walk2d.readWindow(this);
		if (width > 0 && height > 0) {
			var across = Walk2d.visibleWidth / width,
				down = Walk2d.visibleHeight / height;
			zoom = across < down ? across : down;
		}
		Walk2d.placeAt(this, left + width / 2, top + height / 2);
	}

	/** Shakes the view, as a hit or an explosion does. The shake adds to one in progress, up to 1, and fades by itself over a second at
		1. At 1 the view's middle is moved up to 16 design pixels each way each frame, and the moves shrink with the square of what
		remains. The moves are drawn alone: the camera's position is unchanged.

		The moves are random numbers of the camera's own, from a seed fixed for every camera, so a replay shakes the same way. The shake
		fades by the game's seconds, so it stays while the scene is paused, unless its `processMode` is `Always`.

		@param amount  How much to shake, from 0 to 1, clamped. */
	public function shake(amount:Float):Void {
		if (refused("shake"))
			return;
		helix.gyre.renderer.Shake2d.install();
		var added = shakeAmount + (amount > 0 ? amount : 0);
		shakeAmount = added < 1 ? added : 1;
	}

	/** Returns whether a point in the layer is in the camera's view, as drawn this frame.

		@param x  The point's x, in the layer's units.
		@param y  The point's y.
		@param margin  Optional. A point this far outside the view is still counted as in view, in the layer's units. 0 by default.
		@return  True when the point is drawn within the window's visible area, grown by the margin. */
	public function isInView(x:Float, y:Float, margin:Float = 0):Bool {
		Walk2d.computeView(this);
		var grown = margin * Walk2d.viewZoom;
		var windowX = Walk2d.toWindowX(x, y), windowY = Walk2d.toWindowY(x, y);
		return windowX >= Walk2d.visibleX - grown
			&& windowX <= Walk2d.visibleX + Walk2d.visibleWidth + grown
			&& windowY >= Walk2d.visibleY - grown
			&& windowY <= Walk2d.visibleY + Walk2d.visibleHeight + grown;
	}

	// The layer whose camera this is, set as the layer is created; null for any other camera.
	@:allow(helix.gyre)
	var layer:Null<SceneLayer2d> = null;

	// Whether the camera's position is half the window's visible area, placed by the layer: true until the application moves the camera,
	// follows a node or fits a box. The position it was last placed at, compared with its position to notice a move.
	@:allow(helix.gyre)
	var windowPlaced = true;
	@:allow(helix.gyre)
	var placedX = 0.;
	@:allow(helix.gyre)
	var placedY = 0.;

	// The dead zone's width and height, and the bounds, in the layer's units.
	@:allow(helix.gyre)
	var deadZoneWidth = 0.;
	@:allow(helix.gyre)
	var deadZoneHeight = 0.;
	@:allow(helix.gyre)
	var bounded = false;
	@:allow(helix.gyre)
	var boundsLeft = 0.;
	@:allow(helix.gyre)
	var boundsTop = 0.;
	@:allow(helix.gyre)
	var boundsRight = 0.;
	@:allow(helix.gyre)
	var boundsBottom = 0.;

	// The follow applied after the steps, recorded so the frame applies it again before the draw only when update changed what it read:
	// whether it was applied this frame, the target it was applied for, whether it had placed the camera already, and in followRecord the
	// camera's position before it (2 values) and after it (2), then what it read: the target's drawn position (2) and the offset (2).
	// Created by the first follow applied.
	@:allow(helix.gyre)
	var followApplied = false;
	@:allow(helix.gyre)
	var followedTarget:Null<Node2d> = null;
	@:allow(helix.gyre)
	var followedWasFollowing = false;
	@:allow(helix.gyre)
	var followRecord:Null<Array<Float>> = null;

	// Whether the follow has placed the camera since its target was set: its first frame places it at once.
	@:allow(helix.gyre)
	var following = false;

	// The shake remaining, 0 to 1, its move this frame in design pixels, and its random numbers, created by the first shake.
	@:allow(helix.gyre)
	var shakeAmount = 0.;
	@:allow(helix.gyre)
	var shakeX = 0.;
	@:allow(helix.gyre)
	var shakeY = 0.;
	@:allow(helix.gyre)
	var shakeRandom:Null<Random> = null;

	function set_zoom(value:Float):Float
		return zoom = value > .01 ? (value < 100 ? value : 100) : .01;

	function set_followSmoothing(value:Float):Float
		return followSmoothing = value > 0 ? value : 0;
}
