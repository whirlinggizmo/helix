package helix.gyre;

import helix.platform.IEvents;
import helix.platform.MouseButton;
import helix.services.window.Window;

/** Provides the pointer (`Application.pointer`): the mouse, or the first finger down, as one place and one press.

	A press is the mouse's left button's or a finger's, and ends with one release. While it lasts, the other fingers and the mouse are
	ignored, and one of them still down after it is ignored until it is pressed again. A finger that a `UiStick` claims as it lands isn't
	the pointer until it lifts, so another finger can be while the first steers. A press also ends when the window loses focus or is
	hidden, and when the system cancels a touch.

	The pointer is read in `Scene.update`. `pressed` and `released` are true for one frame, as `Actions.isPressed` is, so
	`Scene.fixedUpdate` misses one in a frame without a step and reads it again at each step of a frame with several.

	```haxe
	override function update(delta:Float) {
		var pointer = application.pointer;
		if (pointer.pressed && !pointer.overUi)
			selected = world.pick(pointer.x, pointer.y);
	}
	``` */
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class Pointer {
	/** Gets the pointer's x, in design pixels, the place passed to `SceneLayer2d.pick`. A lifted finger's last place remains. */
	public var x(default, null):Float = 0;

	/** Gets the pointer's y, in design pixels. */
	public var y(default, null):Float = 0;

	/** Gets a value indicating whether the mouse is over the window, or a finger is down or lifted this frame. */
	public var present(default, null):Bool = false;

	/** Gets a value indicating whether the mouse's left button or the finger is down. */
	public var down(default, null):Bool = false;

	/** Gets a value indicating whether the pointer was pressed this frame. A press and a release inside one frame set both. */
	public var pressed(default, null):Bool = false;

	/** Gets a value indicating whether the pointer was released this frame. */
	public var released(default, null):Bool = false;

	/** Gets a value indicating whether the pointer is over a visible panel, button or slider, or drags a control. A game ignores its
		presses then.

		A stick, a label, an image or a bar doesn't count. A press or a release on a control counts for its whole frame, also after the
		control's `onPress` hides it. */
	public var overUi(get, never):Bool;

	// The press's source: the mouse, a finger's id, or NONE while the pointer is up.
	static inline final MOUSE = -1;
	static inline final NONE = -2;

	final application:Application;
	final events:IEvents;
	final window:Window;
	// Where the pointer is, in framebuffer pixels, whether it was placed, and whether a finger placed it.
	var framebufferX = 0.;
	var framebufferY = 0.;
	var placed = false;
	var byFinger = false;
	// Whether the mouse is over the window.
	var mouseOver = false;
	var source = NONE;
	// The finger as the mouse's left button, which the actions read (PointerMouse): whether it is down, and was pressed or released this
	// frame. One that landed on a control isn't.
	var clickDown = false;
	var clickPressed = false;
	var clickReleased = false;
	// Whether the press is a control's: from the press on it through the frame of the release.
	var dragging = false;
	// Whether the pointer was over the UI as it was pressed or released this frame, before the UI's input acted on it.
	var actedOverUi = false;
	// The source of the last press: a mouse released and pressed again inside a frame continues its control's drag, as UiInput reads it.
	var lastSource = NONE;
	// The fingers that landed this frame, and those that lifted before the window's lost focus or hiding; and whether the window lost
	// focus or was hidden.
	final landedFingers:Array<Int> = [];
	final liftedFingers:Array<Int> = [];
	var canceled = false;
	// The fingers a stick claims as they land this frame, and their sticks.
	final stickFingers:Array<Int> = [];
	final claimedSticks:Array<UiNode> = [];
	// What findUnder found at a place in design pixels: a panel, a button or a slider, the topmost button or slider, and the topmost stick
	// without a finger.
	var atX = 0.;
	var atY = 0.;
	var foundAny = false;
	var foundControl:Null<UiNode> = null;
	var foundStick:Null<UiNode> = null;
	// Their z indices' sums.
	var foundControlZ = 0;
	var foundStickZ = 0;

	function new(application:Application) {
		this.application = application;
		window = application.window;
		events = application.platform.events;
		application.platform.useMouse();
		application.platform.useTouch();
	}

	// An application that reads the pointer tracks it from its start, so a press before the first read is reported.
	static function __init__():Void
		Application.installOnStart(application -> install(application));

	// The application's pointer, created and polled from the first call.
	static function install(application:Application):Pointer {
		var pointer = application.installedScenePointer;
		if (pointer == null) {
			application.installedScenePointer = pointer = new Pointer(application);
			application.polls.push(pointer.poll);
			pointer.poll();
		}
		return pointer;
	}

	// Reads the frame's events, in their order.
	function poll():Void {
		pressed = released = actedOverUi = false;
		clickPressed = clickReleased = false;
		canceled = false;
		landedFingers.resize(0);
		liftedFingers.resize(0);
		unclaimSticks();
		if (!down)
			dragging = false;
		for (event in events.events)
			switch event {
				case MouseMove(eventX, eventY):
					moveMouse(eventX, eventY);
				case MouseDown(button, eventX, eventY):
					moveMouse(eventX, eventY);
					if (button == MouseButton.Left)
						press(MOUSE);
				case MouseUp(button, eventX, eventY):
					moveMouse(eventX, eventY);
					if (button == MouseButton.Left)
						release(MOUSE);
				case MouseLeave:
					mouseOver = false;
				case TouchDown(id, eventX, eventY):
					landedFingers.push(id);
					if (!claimedByStick(id) && source == NONE) {
						place(eventX, eventY, true);
						press(id);
						// What claimedByStick found under it.
						if (foundControl == null)
							clickDown = clickPressed = true;
					}
				case TouchMove(id, eventX, eventY):
					if (source == id)
						place(eventX, eventY, true);
				case TouchUp(id, eventX, eventY):
					if (!canceled)
						liftedFingers.push(id);
					if (source == id) {
						place(eventX, eventY, true);
						release(id);
					}
				case FocusLost | Hidden:
					release(source);
					lastSource = NONE;
					canceled = true;
					unclaimSticks();
				case _:
			}
		present = mouseOver || (byFinger && (down || released));
		if (placed) {
			x = window.toDesignX(framebufferX);
			y = window.toDesignY(framebufferY);
		}
		// Read before the UI's input, whose handlers may hide or move what the pointer is on.
		if (pressed || released) {
			actedOverUi = isOverUi();
			if (pressed && !dragging)
				dragging = foundControl != null && isFree(foundControl) && foundControl.canPress();
		}
	}

	function moveMouse(eventX:Float, eventY:Float):Void {
		mouseOver = true;
		if (source == NONE || source == MOUSE)
			place(eventX, eventY, false);
	}

	function place(eventX:Float, eventY:Float, finger:Bool):Void {
		framebufferX = eventX;
		framebufferY = eventY;
		placed = true;
		byFinger = finger;
	}

	function press(by:Int):Void {
		if (source != NONE)
			return;
		// Another press isn't the drag that ended this frame.
		if (by != MOUSE || lastSource != MOUSE)
			dragging = false;
		source = lastSource = by;
		down = pressed = true;
	}

	function release(by:Int):Void {
		if (source == NONE || source != by)
			return;
		source = NONE;
		if (clickDown) {
			clickDown = false;
			clickReleased = true;
		}
		down = false;
		released = true;
	}

	function get_overUi():Bool
		return dragging || actedOverUi || isOverUi();

	// Whether a finger landing this frame is claimed by a stick, as UiInput decides later in the frame: by the touch's place at its lift
	// or the frame's end, the fingers in the order they land, a button or a slider before a stick, and a stick without a finger as the
	// frame began or whose finger landed again before this one.
	function claimedByStick(id:Int):Bool {
		// The finger's touch before this one, lifted this frame, isn't on its stick.
		var before = stickFingers.indexOf(id);
		if (before >= 0) {
			stickFingers[before] = NONE;
			claimedSticks[before] = null;
		}
		var touch = 0;
		for (finger in landedFingers)
			if (finger == id)
				touch++;
		var lastX = 0., lastY = 0.;
		for (event in events.events)
			switch event {
				case TouchDown(finger, eventX, eventY) if (finger == id):
					touch--;
					if (touch == 0) {
						lastX = eventX;
						lastY = eventY;
					}
				case TouchMove(finger, eventX, eventY) | TouchUp(finger, eventX, eventY) if (finger == id && touch == 0):
					lastX = eventX;
					lastY = eventY;
				case _:
			}
		findUnder(window.toDesignX(lastX), window.toDesignY(lastY));
		if (foundControl != null || foundStick == null)
			return false;
		stickFingers.push(id);
		claimedSticks.push(foundStick);
		return true;
	}

	// The fingers sticks claimed this frame aren't on them any more.
	function unclaimSticks():Void {
		stickFingers.resize(0);
		claimedSticks.resize(0);
	}

	// Whether a pointer isn't down on a control, as UiInput decides later in the frame. A finger that was down on the control lifted if it
	// landed again this frame, and the window's lost focus or hiding released each pointer still down.
	function isFree(control:UiNode):Bool {
		var by = control.grabbedBy;
		return by == NONE || landedFingers.indexOf(by) >= 0 || (canceled && liftedFingers.indexOf(by) < 0);
	}

	// Whether the pointer is over a panel, a button or a slider, each where it's placed now.
	function isOverUi():Bool {
		// A lifted finger's last place isn't hovered, though the mouse is elsewhere over the window.
		if (!(byFinger ? down || released : mouseOver)) {
			foundControl = null;
			return false;
		}
		findUnder(x, y);
		return foundAny;
	}

	// Notes the scene's UI nodes at a place in design pixels, each where it's placed now.
	function findUnder(x:Float, y:Float):Void {
		atX = x;
		atY = y;
		foundAny = false;
		foundControl = foundStick = null;
		var scene = application.scene;
		if (scene != null && scene.ui.visible) {
			scene.ui.placeTop();
			walk(scene.ui, scene.ui.zIndex);
		}
	}

	// The visible nodes under a node placed, and those at the place found: of those of a kind, the last with the greatest z index's sum,
	// which is the topmost.
	function walk(node:UiNode, z:Int):Void {
		for (child in node.children) {
			if (!child.visible)
				continue;
			child.place(node.laidLeft, node.laidTop, node.laidWidth, node.laidHeight);
			var sum = z + child.zIndex;
			if (atX >= child.laidLeft
				&& atX < child.laidLeft + child.laidWidth
				&& atY >= child.laidTop
				&& atY < child.laidTop + child.laidHeight) {
				if (child.controlKind == UiNode.STICK_CONTROL) {
					if (isFree(child) && claimedSticks.indexOf(child) < 0 && (foundStick == null || sum >= foundStickZ)) {
						foundStick = child;
						foundStickZ = sum;
					}
				} else if (child.controlKind == UiNode.FOCUSABLE_CONTROL) {
					foundAny = true;
					if (foundControl == null || sum >= foundControlZ) {
						foundControl = child;
						foundControlZ = sum;
					}
				} else if (child.coversPlay())
					foundAny = true;
			}
			walk(child, sum);
		}
	}
}
