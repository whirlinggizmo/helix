package helix.gyre;

import helix.platform.IEvents;
import helix.platform.MouseButton;
import helix.services.window.Window;

/** The pointer a UI node's `hovered` and the UI's input read: where the mouse is while it is over the window and its left button, and
	where each finger is, read from each frame's events. A finger lifted this frame still counts for that frame, so a tap is over its node.
	The window's lost focus and hiding release what is down, and a finger released so is ignored until it lands again.
	Installed by the first read of a node's `hovered` or the first control (`Application.usePointer`), so an application that doesn't read
	it doesn't include it. */
@:noCompletion
@:allow(helix.gyre)
class UiPointer {
	// The mouse, as a pointer's id; a finger's is its own.
	static inline final MOUSE = -1;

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
	// Whether the window's lost focus or hiding released the mouse's left button this frame.
	var mouseCanceled = false;
	// The touches, in the order they landed: those of the fingers down, and those lifted this frame, removed at the next poll. Each has its
	// finger's id and its position in framebuffer pixels. A finger that lifts and lands again inside one frame has two under its id.
	final fingerIds:Array<Int> = [];
	final fingerXs:Array<Float> = [];
	final fingerYs:Array<Float> = [];
	// Whether each touch landed this frame, whether it lifted this frame, and whether the window's lost focus or hiding lifted it.
	final fingerPressed:Array<Bool> = [];
	final fingerLifted:Array<Bool> = [];
	final fingerCanceled:Array<Bool> = [];

	function new(events:IEvents, window:Window) {
		this.events = events;
		this.window = window;
	}

	// Reads the frame's events: the mouse's moves, presses and leaving, the fingers' touches, and the window's lost focus and hiding.
	function poll():Void {
		removeLifted();
		mousePressed = mouseReleased = mouseCanceled = false;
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
					land(id, x, y);
				case TouchMove(id, x, y):
					place(id, x, y);
				case TouchUp(id, x, y):
					var i = place(id, x, y);
					if (i >= 0)
						fingerLifted[i] = true;
				case FocusLost | Hidden:
					cancel();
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

	// Whether the window's lost focus or hiding released a press that began before this frame: the mouse's, or a finger's by its id, whose
	// first touch was down as the frame began.
	function isCanceled(id:Int):Bool {
		if (id == MOUSE)
			return mouseCanceled;
		var i = fingerIds.indexOf(id);
		return i >= 0 && fingerCanceled[i];
	}

	// The touch of a finger before another of its touches, by its index, or -1 when that is the frame's first.
	function findEarlier(index:Int):Int
		return index > 0 ? fingerIds.lastIndexOf(fingerIds[index], index - 1) : -1;

	// Whether a framebuffer position is within a rectangle of design pixels, its right and bottom edges excluded.
	function within(x:Float, y:Float, left:Float, top:Float, right:Float, bottom:Float):Bool {
		var designX = window.toDesignX(x), designY = window.toDesignY(y);
		return designX >= left && designX < right && designY >= top && designY < bottom;
	}

	// A finger landed: a touch added, or a finger already down moved.
	function land(id:Int, x:Float, y:Float):Void {
		if (place(id, x, y) >= 0)
			return;
		fingerIds.push(id);
		fingerXs.push(x);
		fingerYs.push(y);
		fingerPressed.push(true);
		fingerLifted.push(false);
		fingerCanceled.push(false);
	}

	// Moves a finger's touch, and returns its index: -1 for a finger that isn't down, as one the window's lost focus released.
	function place(id:Int, x:Float, y:Float):Int {
		var i = fingerIds.lastIndexOf(id);
		if (i < 0 || fingerLifted[i])
			return -1;
		fingerXs[i] = x;
		fingerYs[i] = y;
		return i;
	}

	// The window lost focus or is hidden: whatever is down is released, and isn't a press when it was pressed this frame.
	function cancel():Void {
		if (mouseDown) {
			mouseDown = mousePressed = false;
			mouseCanceled = true;
		}
		for (i in 0...fingerIds.length)
			if (!fingerLifted[i]) {
				fingerLifted[i] = fingerCanceled[i] = true;
				fingerPressed[i] = false;
			}
	}

	// Removes the touches lifted last frame. Those remaining aren't landing any more.
	function removeLifted():Void {
		var count = 0;
		for (i in 0...fingerIds.length) {
			if (fingerLifted[i])
				continue;
			fingerIds[count] = fingerIds[i];
			fingerXs[count] = fingerXs[i];
			fingerYs[count] = fingerYs[i];
			fingerPressed[count] = fingerLifted[count] = fingerCanceled[count] = false;
			count++;
		}
		fingerIds.resize(count);
		fingerXs.resize(count);
		fingerYs.resize(count);
		fingerPressed.resize(count);
		fingerLifted.resize(count);
		fingerCanceled.resize(count);
	}
}
