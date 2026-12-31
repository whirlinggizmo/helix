package helix.gyre;

/** The UI's input, read each frame before the scene's fixed steps and its `update`: the pointer's presses on the buttons, sliders and
	sticks, the focus moved by the UI's actions, and the controls' own actions set. Installed by the first button, slider or stick, so an
	application without one doesn't include it. Cribbed from helix-legacy's `ui` (its widgets' pointer and focus) and raygui's button
	(a press counted on its release over the button). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class UiInput {
	// The mouse, as a pointer's id; a finger's is its own.
	static inline final MOUSE = UiPointer.MOUSE;
	// The id of a pointer that isn't down on a control.
	static inline final NONE = -2;

	// The controls in the scene's UI this frame, visible, in the tree's order.
	static final controls:Array<UiNode> = [];
	// The controls a pointer is down on, until it lifts.
	static final grabbed:Array<UiNode> = [];

	// Installs the input, called by each control as it is created.
	static function install():Void {
		if (Application.updateUi == null)
			Application.updateUi = update;
	}

	// A frame's input: the controls placed, the pointer's presses, drags and releases, the focus, and the controls' actions.
	static function update(application:Application, scene:Scene):Void {
		var root = scene.ui;
		controls.resize(0);
		if (root.visible && root.children.length > 0) {
			root.placeTop();
			collect(root, root.zIndex);
		}
		var pointer = application.usePointer(),
			window = application.window,
			actions = application.actions;
		application.uiActions.startFrame();
		// A control that left the tree, that can't be pressed now, or whose press the window's lost focus or hiding ended, releases its
		// pointer without a press.
		var i = grabbed.length;
		while (i-- > 0) {
			var c = grabbed[i];
			if (controls.indexOf(c) < 0 || !c.canPress() || pointer.isCanceled(c.grabbedBy)) {
				c.grabbedBy = NONE;
				grabbed.splice(i, 1);
				c.pointerRelease(false);
			}
		}
		for (c in controls)
			c.pointerOver = pointer.isOver(c.laidLeft, c.laidTop, c.laidLeft + c.laidWidth, c.laidTop + c.laidHeight);
		if (pointer.mousePressed)
			press(MOUSE, window.toDesignX(pointer.mouseX), window.toDesignY(pointer.mouseY), false);
		for (k in 0...pointer.fingerIds.length) {
			var id = pointer.fingerIds[k];
			// A finger that lifted and landed again this frame: the control it was on is released before the finger presses, so it may press
			// that control again. The release is reported after the press, as what it calls may change the UI.
			var earlier = pointer.findEarlier(k);
			var left = earlier >= 0 ? findGrabbed(id) : null;
			var over = false;
			if (left != null) {
				var x = window.toDesignX(pointer.fingerXs[earlier]),
					y = window.toDesignY(pointer.fingerYs[earlier]);
				left.pointerDrag(x, y);
				left.grabbedBy = NONE;
				grabbed.remove(left);
				over = within(left, x, y);
			}
			if (pointer.fingerPressed[k])
				press(id, window.toDesignX(pointer.fingerXs[k]), window.toDesignY(pointer.fingerYs[k]), true);
			if (left != null)
				left.pointerRelease(over);
		}
		// Each pointer down on a control drags it, and lifting it releases the control.
		i = grabbed.length;
		while (i-- > 0) {
			var c = grabbed[i], id = c.grabbedBy;
			var x = 0., y = 0., lifted = true;
			if (id == MOUSE) {
				x = pointer.mouseX;
				y = pointer.mouseY;
				lifted = !pointer.mouseDown;
			} else {
				var k = pointer.fingerIds.lastIndexOf(id);
				if (k >= 0) {
					x = pointer.fingerXs[k];
					y = pointer.fingerYs[k];
					lifted = pointer.fingerLifted[k];
				}
			}
			var designX = window.toDesignX(x), designY = window.toDesignY(y);
			c.pointerDrag(designX, designY);
			if (lifted) {
				c.grabbedBy = NONE;
				grabbed.splice(i, 1);
				c.pointerRelease(within(c, designX, designY));
			}
		}
		// The focus, moved by the UI's actions, a slider's own left and right moving its value.
		var focused = root.focusedNode;
		if (focused != null && (controls.indexOf(focused) < 0 || !focused.canFocus()))
			focused = root.focusedNode = null;
		var across = (actions.isPressed("ui-right") ? 1 : 0) - (actions.isPressed("ui-left") ? 1 : 0),
			down = (actions.isPressed("ui-down") ? 1 : 0) - (actions.isPressed("ui-up") ? 1 : 0);
		if (focused != null && across != 0 && focused.stepFocused(across))
			across = 0;
		if (down != 0)
			focused = root.focusedNode = nearest(focused, 0, down);
		else if (across != 0)
			focused = root.focusedNode = nearest(focused, across, 0);
		if (focused != null && actions.isPressed("ui-press"))
			focused.activate();
		var pressDown = focused != null && actions.isDown("ui-press");
		for (c in controls)
			c.updateActions(application.uiActions, actions, pressDown && c == focused);
	}

	// The visible nodes under a node placed, and its controls listed in the tree's order, each with its z index's sum.
	static function collect(node:UiNode, z:Int):Void {
		for (child in node.children) {
			if (!child.visible)
				continue;
			child.place(node.laidLeft, node.laidTop, node.laidWidth, node.laidHeight);
			var sum = z + child.zIndex;
			if (child.controlKind != UiNode.NOT_CONTROL) {
				child.drawnZ = sum;
				controls.push(child);
			}
			collect(child, sum);
		}
	}

	// A pointer pressed at a place in design pixels: the topmost button or slider under it receives it, or else, for a finger, the
	// topmost stick under it without a finger. A button or slider that can't be pressed receives it without acting, and a stick under it
	// doesn't receive it.
	static function press(id:Int, x:Float, y:Float, finger:Bool):Void {
		var top:Null<UiNode> = null, stick:Null<UiNode> = null;
		for (c in controls) {
			if (!within(c, x, y))
				continue;
			if (c.controlKind == UiNode.FOCUSABLE_CONTROL) {
				if (top == null || c.drawnZ >= top.drawnZ)
					top = c;
			} else if (c.grabbedBy == NONE && (stick == null || c.drawnZ >= stick.drawnZ))
				stick = c;
		}
		if (top != null) {
			if (top.grabbedBy == NONE && top.canPress())
				grab(top, id, x, y);
		} else if (finger && stick != null)
			grab(stick, id, x, y);
	}

	// The control a pointer is down on, or null.
	static function findGrabbed(id:Int):Null<UiNode> {
		for (c in grabbed)
			if (c.grabbedBy == id)
				return c;
		return null;
	}

	static function grab(c:UiNode, id:Int, x:Float, y:Float):Void {
		c.grabbedBy = id;
		grabbed.push(c);
		c.pointerPress(x, y);
	}

	// Whether a place in design pixels is within a control's rectangle, its right and bottom edges excluded.
	static function within(c:UiNode, x:Float, y:Float):Bool
		return x >= c.laidLeft && x < c.laidLeft + c.laidWidth && y >= c.laidTop && y < c.laidTop + c.laidHeight;

	// The control the focus moves to from another in a direction: the nearest focusable one whose centre lies that way, the distance
	// across the direction counting twice. The first focusable control when the focus isn't on any, and the same control when another
	// doesn't lie that way.
	static function nearest(from:Null<UiNode>, across:Int, down:Int):Null<UiNode> {
		if (from == null) {
			for (c in controls)
				if (c.canFocus())
					return c;
			return null;
		}
		var fromX = from.laidLeft + from.laidWidth / 2,
			fromY = from.laidTop + from.laidHeight / 2;
		var best:Null<UiNode> = null, bestScore = Math.POSITIVE_INFINITY;
		for (c in controls) {
			if (c == from || !c.canFocus())
				continue;
			var dx = c.laidLeft + c.laidWidth / 2 - fromX,
				dy = c.laidTop + c.laidHeight / 2 - fromY;
			var along = dx * across + dy * down;
			if (along <= 0)
				continue;
			var score = along + 2 * Math.abs(across != 0 ? dy : dx);
			if (score < bestScore) {
				bestScore = score;
				best = c;
			}
		}
		return best != null ? best : from;
	}
}
