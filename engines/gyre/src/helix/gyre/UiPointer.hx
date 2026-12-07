package helix.gyre;

import helix.platform.IEvents;
import helix.platform.MouseButton;
import helix.services.window.Window;

/** The pointer a UI node's `hovered` and the UI's input read: where the mouse is while it is over the window and its left button, and
	where each finger is, read from each frame's events. A finger lifted this frame still counts for that frame, so a tap is over its node.
	Installed by the first read of a node's `hovered` or the first control (`Application.usePointer`), so an application that doesn't read
	it doesn't include it. */
@:noCompletion
@:allow(helix.gyre)
class UiPointer {
	final events:IEvents;
	final window:Window;
	// The mouse's position in framebuffer pixels, and whether it is over the window.
	var mouseX = 0.;
	var mouseY = 0.;
	var mouseOver = false;
	// Whether the mouse's left button is down, and whether it was pressed or released this frame.
	var mouseDown = false;
	var mousePressed = false;
	var mouseReleased = false;
	// The fingers down, or lifted this frame: their ids and positions in framebuffer pixels.
	final fingerIds:Array<Int> = [];
	final fingerXs:Array<Float> = [];
	final fingerYs:Array<Float> = [];
	// Whether each finger landed this frame.
	final fingerPressed:Array<Bool> = [];
	// The fingers lifted this frame, removed at the next poll.
	final lifted:Array<Int> = [];

	function new(events:IEvents, window:Window) {
		this.events = events;
		this.window = window;
	}

	// Reads the frame's events: the mouse's moves, presses and leaving, and the fingers' touches.
	function poll():Void {
		for (id in lifted)
			removeFinger(id);
		lifted.resize(0);
		for (i in 0...fingerPressed.length)
			fingerPressed[i] = false;
		mousePressed = mouseReleased = false;
		for (event in events.events)
			switch event {
				case MouseMove(x, y):
					mouseX = x;
					mouseY = y;
					mouseOver = true;
				case MouseDown(button, x, y):
					mouseX = x;
					mouseY = y;
					mouseOver = true;
					if (button == MouseButton.Left && !mouseDown) {
						mouseDown = true;
						mousePressed = true;
					}
				case MouseUp(button, x, y):
					mouseX = x;
					mouseY = y;
					mouseOver = true;
					if (button == MouseButton.Left && mouseDown) {
						mouseDown = false;
						mouseReleased = true;
					}
				case MouseLeave:
					mouseOver = false;
				case TouchDown(id, x, y):
					placeFinger(id, x, y);
					fingerPressed[fingerIds.indexOf(id)] = true;
				case TouchMove(id, x, y):
					placeFinger(id, x, y);
				case TouchUp(id, x, y):
					placeFinger(id, x, y);
					lifted.push(id);
				case _:
			}
	}

	// Whether the mouse or a finger is within a rectangle of design pixels.
	function isOver(left:Float, top:Float, right:Float, bottom:Float):Bool {
		if (mouseOver && within(mouseX, mouseY, left, top, right, bottom))
			return true;
		for (i in 0...fingerIds.length)
			if (within(fingerXs[i], fingerYs[i], left, top, right, bottom))
				return true;
		return false;
	}

	// Whether a finger, by its index, was lifted this frame.
	function isFingerLifted(index:Int):Bool
		return lifted.indexOf(fingerIds[index]) >= 0;

	// Whether a framebuffer position is within a rectangle of design pixels, its right and bottom edges excluded.
	function within(x:Float, y:Float, left:Float, top:Float, right:Float, bottom:Float):Bool {
		var designX = window.toDesignX(x), designY = window.toDesignY(y);
		return designX >= left && designX < right && designY >= top && designY < bottom;
	}

	function placeFinger(id:Int, x:Float, y:Float):Void {
		var i = fingerIds.indexOf(id);
		if (i < 0) {
			fingerIds.push(id);
			fingerXs.push(x);
			fingerYs.push(y);
			fingerPressed.push(false);
			return;
		}
		fingerXs[i] = x;
		fingerYs[i] = y;
	}

	function removeFinger(id:Int):Void {
		var i = fingerIds.indexOf(id);
		if (i < 0)
			return;
		fingerIds.splice(i, 1);
		fingerXs.splice(i, 1);
		fingerYs.splice(i, 1);
		fingerPressed.splice(i, 1);
	}
}
