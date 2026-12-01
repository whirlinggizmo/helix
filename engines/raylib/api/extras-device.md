# Device

[Back to the library](README.md)

## Device

*class* in [`engines/raylib/src/helix/raylib/extras/Device.hx`](../src/helix/raylib/extras/Device.hx), `import helix.raylib.extras.Device;`

Provides what a game requires from the device that raylib 5.5 doesn't have a call for, helix-raylib's own: the safe area around a notch, what the device is, whether the window can close or go fullscreen, the screen's orientation, and the device's tilt. Imported apart: `import helix.raylib.extras.Device.*;`. The example `engines/raylib/examples/extras/device` uses it.

Each returns a result on every target. Where a target doesn't have such a thing the result indicates so (a tilt unavailable natively, the whole window as the safe area on a desktop) rather than the call failing to compile. Each `...Async` call reports its result at a later poll, never during the call. An application that doesn't call any of them doesn't link any of them.

```haxe
static inline var ORIENTATION_ANY:Int
static inline var ORIENTATION_LANDSCAPE:Int
static inline var ORIENTATION_PORTRAIT:Int
static inline var TILT_STATUS_OFF:Int
static inline var TILT_STATUS_WAITING_FOR_TAP:Int
static inline var TILT_STATUS_STARTING:Int
static inline var TILT_STATUS_ON:Int
static inline var TILT_STATUS_REFUSED:Int
static inline var TILT_STATUS_UNAVAILABLE:Int
static inline var TILT_STATUS_NEEDS_HTTPS:Int
static function IsPlatformWeb():Bool
```

- `ORIENTATION_ANY`: The screen following the device's orientation, or released.
- `ORIENTATION_LANDSCAPE`: The screen locked wider than tall.
- `ORIENTATION_PORTRAIT`: The screen locked taller than wide.
- `TILT_STATUS_OFF`: The tilt isn't read: it was never requested (`EnableTiltAsync`), or it was disabled (`DisableTilt`).
- `TILT_STATUS_WAITING_FOR_TAP`: The tilt waits for the next tap, where the system requests permission.
- `TILT_STATUS_STARTING`: The tilt was requested (`EnableTiltAsync`), and the first reading is awaited. The first reading enables the tilt. After a second and a half without a reading, the tilt is unavailable.
- `TILT_STATUS_ON`: The tilt is read.
- `TILT_STATUS_REFUSED`: Permission was refused.
- `TILT_STATUS_UNAVAILABLE`: The device doesn't report any readings: there isn't a sensor, or its sensors didn't respond.
- `TILT_STATUS_NEEDS_HTTPS`: The application isn't served securely, and the system doesn't report any readings.
- `IsPlatformWeb`: Returns whether the application is built for a browser page rather than natively. See `GetPlatformOS` for naming the operating system.
  - returns: True in a page.

  It is determined as the application builds, so the code for the other target is omitted from the build, as with `#if js`.

### device: the safe area, the device, the window's abilities, orientation and tilt

```haxe
static function GetWindowSafeArea(?out:Rectangle):Rectangle
static function GetPlatformOS():String
static function IsTouchAvailable():Bool
static function IsFinePointerAvailable():Bool
static function EnableTouchEmulation():Void
static function DisableTouchEmulation():Void
static function IsTouchEmulated():Bool
static function IsWindowCloseable():Bool
static function IsFullscreenAvailable():Bool
static function SetScreenOrientationAsync(orientation:Int, ?done:() -> Void, ?failed:String -> Void):Void
static function GetScreenOrientation():Int
static function EnableTiltAsync(?done:() -> Void, ?failed:String -> Void):Void
static function DisableTilt():Void
static function GetTilt(?out:Vector2):Vector2
static function SetTiltRange(degrees:Float):Void
static function GetTiltStatus():Int
static function IsTiltCalibrating():Bool
static function IsTiltReady():Bool
static function CalibrateTilt():Void
```

- `GetWindowSafeArea`: Returns the part of the window that isn't covered by a notch, rounded corner or system bar, in the screen's coordinates as `GetScreenWidth` measures them.
  - `out`: Optional. The rectangle to populate; a new one when omitted.
  - returns: The safe area.

  A HUD and buttons are placed inside it.

  Where the window isn't covered, as on a desktop, it is the whole window.
- `GetPlatformOS`: Returns the operating system's name in lowercase, or "" where the platform doesn't name one. See `IsPlatformWeb` for whether the application is built for a page.
  - returns: The system's name.

  The names are "windows", "macos", "linux", "android", "ios" and "chromeos".
- `IsTouchAvailable`: Returns whether the device has touch. A trackpad isn't touch. See `IsFinePointerAvailable` for whether there is a mouse, a trackpad or a pen.
  - returns: True with touch.

  A laptop may have both touch and a mouse.
- `IsFinePointerAvailable`: Returns whether the device has a fine pointer, such as a mouse, a trackpad or a pen. See `IsTouchAvailable` for whether there is touch.
  - returns: True with a fine pointer.

  False on a phone or a tablet alone.
- `EnableTouchEmulation`: Enables touch emulation: the left mouse button works as one finger. See `DisableTouchEmulation` for ending touch emulation.
  A press of the left mouse button lands a finger at the pointer, and releasing the left mouse button lifts the finger. The touch functions (`GetTouchPointCount`, `GetTouchPosition`, `GetTouchPointId`) and the virtual gamepad (`VirtualGamepad`) read the finger as a touch.

  The finger counts as a touch does: a free finger counts as the mouse and as a touch point, and a finger the virtual gamepad captures doesn't count as either.

  On a device with touch, a touch and the left mouse button both work as fingers.

  Touch emulation applies at the next press of the left mouse button, before or after `EnableVirtualGamepad`.

  `IsTouchAvailable` is unchanged.
- `DisableTouchEmulation`: Disables touch emulation (`EnableTouchEmulation`): the left mouse button works as the mouse alone. A finger down from the left mouse button lifts.
- `IsTouchEmulated`: Returns whether touch emulation is enabled (`EnableTouchEmulation`).
  - returns: True while the left mouse button works as a finger.
- `IsWindowCloseable`: Returns whether `CloseWindow` removes the window. Where it doesn't, the window stays, cleared, and a game may hide its Quit.
  - returns: True where `CloseWindow` removes the window.
- `IsFullscreenAvailable`: Returns whether the window can switch to fullscreen. See `ToggleFullscreen` for requesting it.
  - returns: True where `ToggleFullscreen` can be granted.

  False where the system doesn't allow it, as on an iPhone.
- `SetScreenOrientationAsync`: Asynchronously requests the screen to be locked one way up, or released. See `GetScreenOrientation` for reading how it is locked.
  - `orientation`: `ORIENTATION_LANDSCAPE`, `ORIENTATION_PORTRAIT`, or `ORIENTATION_ANY` to release a lock.
  - `done`: Optional. Called once the screen is locked, or once it is refused, at a later poll.
  - `failed`: Optional. Receives why it was refused; when omitted, it is logged.

  Refused where the system doesn't lock the screen, as natively and on iOS. Some systems lock it only in fullscreen, so an application requests it once `IsWindowFullscreen()` is true.

  Where the lock is refused, a game displays "turn your device" when the shape is wrong (`GetScreenWidth() < GetScreenHeight()`).

  A value that isn't an `ORIENTATION_` value is refused.
- `GetScreenOrientation`: Returns how the screen is locked for the application, as `SetScreenOrientationAsync` requested, or `ORIENTATION_ANY` when it isn't locked.
  - returns: `ORIENTATION_ANY`, `ORIENTATION_LANDSCAPE` or `ORIENTATION_PORTRAIT`.

  The screen is released as the window exits fullscreen.
- `EnableTiltAsync`: Asynchronously requests the device's tilt readings, for a game steered by tilting a phone. See `GetTilt` for reading them and `DisableTilt` for stopping them.
  - `done`: Optional. Called once readings arrive, at a later poll.
  - `failed`: Optional. Receives why there won't be any: refused, not served securely, or a missing sensor; when omitted, it is logged.

  Refused where the device doesn't have a tilt sensor, as natively.

  The system may request permission at the next tap. A game requests the readings before the tap that starts play, and that tap also requests permission.
- `DisableTilt`: Stops the tilt's readings. See `EnableTiltAsync` for requesting them.
  A permission granted stays granted.
- `GetTilt`: Returns the tilt from level, turned with the screen, each axis -1 to 1. See `CalibrateTilt` for setting what reads as level.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The tilt.

  x is across the screen and y is down it.

  A full tilt of 1 is `SetTiltRange`'s angle.

  The tilt is 0 until readings arrive, and while level is being measured (`IsTiltCalibrating`).
- `SetTiltRange`: Sets the angle, in degrees, that reads as a full tilt of 1. It defaults to 30.
  - `degrees`: The angle.
- `GetTiltStatus`: Returns the tilt's status: `TILT_STATUS_OFF`, `TILT_STATUS_WAITING_FOR_TAP`, `TILT_STATUS_STARTING`, `TILT_STATUS_ON`, `TILT_STATUS_REFUSED`, `TILT_STATUS_UNAVAILABLE` or `TILT_STATUS_NEEDS_HTTPS`. A game displays "tap to allow tilt" while the tilt waits for a tap.
  - returns: The status.
- `IsTiltCalibrating`: Returns whether level is being measured: the tilt is on, and reads 0 until the device remains steady for half a second. Level is measured when the readings start, after the screen turns, and after `CalibrateTilt`. A game displays "hold steady" meanwhile.
  - returns: True while level is being measured.
- `IsTiltReady`: Returns whether the tilt steers: the tilt is on (`TILT_STATUS_ON`) and level is measured (`IsTiltCalibrating` is false). A game starts a race, or resumes one, while this is true.
  - returns: True while the tilt steers.
- `CalibrateTilt`: Measures level again: the tilt reads 0 until the device remains steady for half a second, and the device's orientation then becomes level (`IsTiltCalibrating`). A game's "Level" button is this call. See `GetTilt` for reading the tilt from level.
