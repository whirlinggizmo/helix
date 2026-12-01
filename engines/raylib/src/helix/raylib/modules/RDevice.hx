package helix.raylib.modules;

#if !macro
import helix.raylib.*;
import helix.raylib.internal.Answers;
import helix.raylib.internal.Runtime;
#end

/** Provides what a game requires from the device that raylib 5.5 doesn't have a call for: the safe area, the device, the window's
	abilities, the screen's orientation and the tilt.

	`helix.raylib.extras.Device` forwards to each member (`tools/gen_raylib.py`). */
@:noCompletion
@:allow(helix.raylib)
class RDevice {
	#if !macro
	// ---- Safe area ----

	/** Returns the part of the window that isn't covered by a notch, rounded corner or system bar, in the screen's coordinates as
		`GetScreenWidth` measures them.

		A HUD and buttons are placed inside it.

		Where the window isn't covered, as on a desktop, it is the whole window.

		@param out  Optional. The rectangle to populate; a new one when omitted.
		@return  The safe area. */
	static function GetWindowSafeArea(?out:Rectangle):Rectangle {
		var screen = Runtime.screen;
		if (out == null)
			return new Rectangle(screen.safeAreaX, screen.safeAreaY, screen.safeAreaWidth, screen.safeAreaHeight);
		out.x = screen.safeAreaX;
		out.y = screen.safeAreaY;
		out.width = screen.safeAreaWidth;
		out.height = screen.safeAreaHeight;
		return out;
	}

	// ---- Device ----

	/** Returns the operating system's name in lowercase, or "" where the platform doesn't name one. See `IsPlatformWeb` for whether the
		application is built for a page.

		The names are "windows", "macos", "linux", "android", "ios" and "chromeos".

		@return  The system's name. */
	static function GetPlatformOS():String {
		return Runtime.system.device.os;
	}

	/** Returns whether the device has touch. A trackpad isn't touch. See `IsFinePointerAvailable` for whether there is a mouse, a trackpad
		or a pen.

		A laptop may have both touch and a mouse.

		@return  True with touch. */
	static function IsTouchAvailable():Bool {
		return Runtime.touch().available;
	}

	/** Returns whether the device has a fine pointer, such as a mouse, a trackpad or a pen. See `IsTouchAvailable` for whether there is touch.

		False on a phone or a tablet alone.

		@return  True with a fine pointer. */
	static function IsFinePointerAvailable():Bool {
		return Runtime.system.device.finePointer;
	}

	/** Enables touch emulation: the left mouse button works as one finger. See `DisableTouchEmulation` for ending touch emulation.

		A press of the left mouse button lands a finger at the pointer, and releasing the left mouse button lifts the finger. The touch
		functions (`GetTouchPointCount`, `GetTouchPosition`, `GetTouchPointId`) and the virtual gamepad (`VirtualGamepad`) read the
		finger as a touch.

		The finger counts as a touch does: a free finger counts as the mouse and as a touch point, and a finger the virtual gamepad
		captures doesn't count as either.

		On a device with touch, a touch and the left mouse button both work as fingers.

		Touch emulation applies at the next press of the left mouse button, before or after `EnableVirtualGamepad`.

		`IsTouchAvailable` is unchanged. */
	static function EnableTouchEmulation():Void {
		Runtime.touch().emulated = true;
	}

	/** Disables touch emulation (`EnableTouchEmulation`): the left mouse button works as the mouse alone. A finger down from the left
		mouse button lifts. */
	static function DisableTouchEmulation():Void {
		Runtime.touch().emulated = false;
	}

	/** Returns whether touch emulation is enabled (`EnableTouchEmulation`).

		@return  True while the left mouse button works as a finger. */
	static function IsTouchEmulated():Bool {
		return Runtime.touch().emulated;
	}

	// ---- Window ----

	/** Returns whether `CloseWindow` removes the window. Where it doesn't, the window stays, cleared, and a game may hide its Quit.

		@return  True where `CloseWindow` removes the window. */
	static function IsWindowCloseable():Bool {
		return Runtime.window.canClose();
	}

	/** Returns whether the window can switch to fullscreen. See `ToggleFullscreen` for requesting it.

		False where the system doesn't allow it, as on an iPhone.

		@return  True where `ToggleFullscreen` can be granted. */
	static function IsFullscreenAvailable():Bool {
		return Runtime.window.canFullscreen();
	}

	// ---- Orientation ----

	/** Asynchronously requests the screen to be locked one way up, or released. See `GetScreenOrientation` for reading how it is
		locked.

		Refused where the system doesn't lock the screen, as natively and on iOS. Some systems lock it only in fullscreen, so an
		application requests it once `IsWindowFullscreen()` is true.

		Where the lock is refused, a game displays "turn your device" when the shape is wrong (`GetScreenWidth() < GetScreenHeight()`).

		A value that isn't an `ORIENTATION_` value is refused.

		@param orientation  `ORIENTATION_LANDSCAPE`, `ORIENTATION_PORTRAIT`, or `ORIENTATION_ANY` to release a lock.
		@param done  Optional. Called once the screen is locked, or once it is refused, at a later poll.
		@param failed  Optional. Receives why it was refused; when omitted, it is logged. */
	static function SetScreenOrientationAsync(orientation:Int, ?done:Void->Void, ?failed:String->Void):Void {
		if (orientation < 0 || orientation > 2) {
			Runtime.later(() -> Answers.refuse("SetScreenOrientationAsync", '$orientation is not an ORIENTATION_ value', failed));
			return;
		}
		var window = Runtime.window;
		Answers.ask("SetScreenOrientationAsync", (granted, refused) -> window.requestOrientation(cast orientation, granted, refused),
			"the screen can't be locked one way up here", done, failed);
	}

	/** Returns how the screen is locked for the application, as `SetScreenOrientationAsync` requested, or `ORIENTATION_ANY` when it
		isn't locked.

		The screen is released as the window exits fullscreen.

		@return  `ORIENTATION_ANY`, `ORIENTATION_LANDSCAPE` or `ORIENTATION_PORTRAIT`. */
	static function GetScreenOrientation():Int {
		return Runtime.window.orientation;
	}

	// ---- Tilt ----

	/** Asynchronously requests the device's tilt readings, for a game steered by tilting a phone. See `GetTilt` for
		reading them and `DisableTilt` for stopping them.

		Refused where the device doesn't have a tilt sensor, as natively.

		The system may request permission at the next tap. A game requests the readings before the tap that starts play, and that tap
		also requests permission.

		@param done  Optional. Called once readings arrive, at a later poll.
		@param failed  Optional. Receives why there won't be any: refused, not served securely, or a missing sensor; when omitted, it is
			logged. */
	static function EnableTiltAsync(?done:Void->Void, ?failed:String->Void):Void {
		var tilt = Runtime.tilt();
		Answers.ask("EnableTiltAsync", (granted, refused) -> tilt.requestAccess(granted, refused), "the tilt can't be read here", done, failed);
	}

	/** Stops the tilt's readings. See `EnableTiltAsync` for requesting them.

		A permission granted stays granted. */
	static function DisableTilt():Void {
		Runtime.tilt().releaseAccess();
	}

	/** Returns the tilt from level, turned with the screen, each axis -1 to 1. See `CalibrateTilt` for setting what reads as level.

		x is across the screen and y is down it.

		A full tilt of 1 is `SetTiltRange`'s angle.

		The tilt is 0 until readings arrive, and while level is being measured (`IsTiltCalibrating`).

		@param out  Optional. The vector to populate; a new one when omitted.
		@return  The tilt. */
	static function GetTilt(?out:Vector2):Vector2 {
		var tilt = Runtime.tilt();
		var x = tilt.getAxis(X), y = tilt.getAxis(Y);
		return out == null ? new Vector2(x, y) : out.set(x, y);
	}

	/** Sets the angle, in degrees, that reads as a full tilt of 1. It defaults to 30.

		@param degrees  The angle. */
	static function SetTiltRange(degrees:Float):Void {
		Runtime.tilt().range = degrees;
	}

	/** Returns the tilt's status: `TILT_STATUS_OFF`, `TILT_STATUS_WAITING_FOR_TAP`, `TILT_STATUS_STARTING`, `TILT_STATUS_ON`,
		`TILT_STATUS_REFUSED`, `TILT_STATUS_UNAVAILABLE` or `TILT_STATUS_NEEDS_HTTPS`. A game displays "tap to allow tilt" while the tilt
		waits for a tap.

		@return  The status. */
	static function GetTiltStatus():Int {
		return switch Runtime.tilt().status {
			case Off: 0;
			case WaitingForTap: 1;
			case Starting: 2;
			case On: 3;
			case Refused: 4;
			case Unavailable: 5;
			case NeedsHttps: 6;
		}
	}

	/** Returns whether level is being measured: the tilt is on, and reads 0 until the device remains steady for half a second. Level
		is measured when the readings start, after the screen turns, and after `CalibrateTilt`. A game displays "hold steady" meanwhile.

		@return  True while level is being measured. */
	static function IsTiltCalibrating():Bool {
		return Runtime.tilt().calibrating;
	}

	/** Returns whether the tilt steers: the tilt is on (`TILT_STATUS_ON`) and level is measured (`IsTiltCalibrating` is false). A game
		starts a race, or resumes one, while this is true.

		@return  True while the tilt steers. */
	static function IsTiltReady():Bool {
		return Runtime.tilt().ready;
	}

	/** Measures level again: the tilt reads 0 until the device remains steady for half a second, and the device's orientation then
		becomes level (`IsTiltCalibrating`). A game's "Level" button is this call. See `GetTilt` for reading the tilt from level. */
	static function CalibrateTilt():Void {
		Runtime.tilt().calibrate();
	}
	#end
}
