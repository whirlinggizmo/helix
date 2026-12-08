package helix.platform;

/** Represents one window or device event, as `IEvents.poll` delivers it.

	Positions are in framebuffer pixels from the window's top-left corner. A key is its physical position on a US layout (`Key`).
	Right-hand modifiers are reported as the left-hand ones. */
enum Event {
	/** A key was pressed. repeat is true when the OS repeats a key that is down. */
	KeyDown(key:Key, repeat:Bool);

	/** A key was released. */
	KeyUp(key:Key);

	/** Characters were typed. It arrives only while `IKeyboard.textInput` is on. */
	Text(text:String);

	/** The mouse moved over the window. */
	MouseMove(x:Float, y:Float);

	/** A mouse button was pressed. */
	MouseDown(button:MouseButton, x:Float, y:Float);

	/** A mouse button was released. */
	MouseUp(button:MouseButton, x:Float, y:Float);

	/** The mouse left the window. */
	MouseLeave;

	/** The wheel turned, in notches. A scroll right and a scroll up (the wheel's top rolled forward, toward the screen) are positive. */
	Wheel(dx:Float, dy:Float);

	/** A finger touched the screen. id is the smallest one that isn't used by any finger down, and stays the same for that finger until it
		lifts. */
	TouchDown(id:Int, x:Float, y:Float);

	/** A finger moved. */
	TouchMove(id:Int, x:Float, y:Float);

	/** A finger lifted, or the OS canceled the touch. */
	TouchUp(id:Int, x:Float, y:Float);

	/** Reports the device's orientation while tilt access is granted (`ITilt.requestAccess`). beta and gamma are in degrees, and
		screenAngle is the screen's angle. */
	Tilt(beta:Float, gamma:Float, screenAngle:Float);

	/** The tilt's status changed. */
	TiltState(status:TiltStatus);

	/** The first press: a key or a mouse button pressed, or a finger lifted, for the first time.

		In a browser that press unlocks the page, which may then play sound, request tilt and enter fullscreen. It arrives once, before
		that press's own event, on every target, so an application's "press any key" start flows the same everywhere (`IEvents.unlocked`).
		A finger counts as it lifts, as a browser counts a tap then. A gamepad's press doesn't count, as a browser doesn't treat a gamepad's
		press as a user activation. */
	Unlocked;

	/** A gamepad was connected in a slot, 0 to 3. */
	GamepadConnected(slot:Int);

	/** The gamepad in a slot was disconnected. Its buttons count as up. */
	GamepadDisconnected(slot:Int);

	/** A gamepad's button was pressed. A trigger is also a button, down when pulled past half way. */
	GamepadButtonDown(slot:Int, button:GamepadButton);

	/** A gamepad's button was released. Natively, the Guide button's release arrives at least a quarter second after its press. */
	GamepadButtonUp(slot:Int, button:GamepadButton);

	/** The drawable area changed size, in framebuffer pixels. */
	Resized(width:Int, height:Int);

	/** The window received the keyboard. */
	FocusGained;

	/** The window lost the keyboard. Just before it, each key still down arrives as a `KeyUp`. */
	FocusLost;

	/** The window is visible again, because it was restored or its page moved to the front. */
	Shown;

	/** The window isn't visible, because it is minimized or hidden, or its page is in the background. */
	Hidden;

	/** Closing the window was requested, by its close button, a key combination or the OS. The application decides whether to close it.

		It arrives only natively. A page doesn't receive it, because a closing tab doesn't provide a frame to decide in. A page's end is
		`IWindow.onClose`. */
	CloseRequested;

	/** Files were dropped on the window, count of them. `IWindow.readDroppedFile` reads each, 0 to count - 1, until the next
		`FilesDropped`.

		Every file dropped since the last poll is in the one event: natively from the desktop's drag and drop, in a page dropped on the
		canvas. A dropped directory isn't a file and isn't counted. */
	FilesDropped(count:Int);

	/** The GPU's context is lost. In a page, the WebGL context was lost to a GPU reset or an evicted tab. Until `GraphicsRestored`, the
		graphics accept every call and don't draw anything. */
	GraphicsLost;

	/** The GPU's context is restored after `GraphicsLost`, and the graphics have recreated what they could under their handles
		(`IGraphics`): textures and static buffers are lost, for their owner to create again. */
	GraphicsRestored;
}
