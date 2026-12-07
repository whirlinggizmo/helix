package helix.gyre;

import helix.platform.IEvents;
import helix.services.screen.Screen;

/** The pointer a UI node's `hovered` reads: where the mouse is while it is over the window, and where each finger is, read from each
	frame's events. A finger lifted this frame still counts for that frame, so a tap is over its node. Installed by the first read of a
	node's `hovered` (`Application.usePointer`), so an application that doesn't read it doesn't include it. */
@:noCompletion
@:allow(helix.gyre)
class UiPointer {
	final events:IEvents;
	final screen:Screen;
	// The mouse's position in framebuffer pixels, and whether it is over the window.
	var mouseX = 0.;
	var mouseY = 0.;
	var mouseOver = false;
	// The fingers down, or lifted this frame: their ids and positions in framebuffer pixels.
	final fingerIds:Array<Int> = [];
	final fingerXs:Array<Float> = [];
	final fingerYs:Array<Float> = [];
	// The fingers lifted this frame, removed at the next poll.
	final lifted:Array<Int> = [];

	function new(events:IEvents, screen:Screen) {
		this.events = events;
		this.screen = screen;
	}

	// Reads the frame's events: the mouse's moves, presses and leaving, and the fingers' touches.
	function poll():Void {
		for (id in lifted)
			removeFinger(id);
		lifted.resize(0);
		for (event in events.events)
			switch event {
				case MouseMove(x, y) | MouseDown(_, x, y) | MouseUp(_, x, y):
					mouseX = x;
					mouseY = y;
					mouseOver = true;
				case MouseLeave:
					mouseOver = false;
				case TouchDown(id, x, y) | TouchMove(id, x, y):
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

	// Whether a framebuffer position is within a rectangle of design pixels, its right and bottom edges excluded.
	function within(x:Float, y:Float, left:Float, top:Float, right:Float, bottom:Float):Bool {
		var designX = screen.toDesignX(x), designY = screen.toDesignY(y);
		return designX >= left && designX < right && designY >= top && designY < bottom;
	}

	function placeFinger(id:Int, x:Float, y:Float):Void {
		var i = fingerIds.indexOf(id);
		if (i < 0) {
			fingerIds.push(id);
			fingerXs.push(x);
			fingerYs.push(y);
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
	}
}
