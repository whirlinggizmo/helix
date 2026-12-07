package helix.platform;

import haxe.io.Bytes;

/** Defines the window an application draws in, with its title, size, position, fullscreen, visibility and displays.

	In a page the window is the page. Its title is the document's and its size is the viewport's, while fullscreen and visibility apply to
	the canvas. Sizes are in logical pixels unless they are named as framebuffer pixels.

	A request is for something the platform may refuse, or grant later. One of its `done` or `failed` is called once, never during the
	call: `done` once the window reflects it, and `failed` with the reason where it isn't fulfilled. Natively the result arrives at a
	later `IEvents.poll`, and a request the window manager ignores fails after a second. In a page, what a page can't perform fails at
	the next `IEvents.poll`. A request returns false, without calling either, only where its doc specifies. A `can` method indicates
	whether to offer it at all.

	The window doesn't report anything by itself. What happens to it, such as being resized, focused, minimized or requested to close,
	arrives as events from `IEvents.poll`. */
interface IWindow {
	/** Gets the drawable area's width, in framebuffer pixels. */
	var framebufferWidth(get, never):Int;

	/** Gets the drawable area's height, in framebuffer pixels. */
	var framebufferHeight(get, never):Int;

	/** Gets the number of framebuffer pixels per logical pixel. */
	var pixelRatio(get, never):Float;

	/** Gets a value indicating whether the window has the keyboard, as of the last `IEvents.poll`. */
	var focused(get, never):Bool;

	/** Gets or sets the title bar's text. In a page it is the document's title. */
	var title(get, set):String;

	/** Gets the window's inner width, in logical pixels. In a page it is the viewport's width. */
	var width(get, never):Int;

	/** Gets the window's inner height, in logical pixels. In a page it is the viewport's height. */
	var height(get, never):Int;

	/** Gets the left edge of the safe area, in logical pixels from the window's left.

		The safe area is the part of the window that a notch, rounded corner or system bar doesn't cover, where a HUD and buttons are
		placed; the window's whole inside where the window isn't covered, as on a desktop. Natively it is SDL's
		(`SDL_GetWindowSafeArea`). In a page it is the viewport less CSS's `env(safe-area-inset-*)`, which a browser reports only to a
		page whose viewport meta tag has `viewport-fit=cover`
		(`<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">`): without it the browser confines the
		page to the safe area itself, and the safe area is the whole viewport. */
	var safeAreaX(get, never):Int;

	/** Gets the top edge of the safe area, in logical pixels from the window's top. `safeAreaX` describes the safe area. */
	var safeAreaY(get, never):Int;

	/** Gets the safe area's width, in logical pixels. `safeAreaX` describes the safe area. */
	var safeAreaWidth(get, never):Int;

	/** Gets the safe area's height, in logical pixels. `safeAreaX` describes the safe area. */
	var safeAreaHeight(get, never):Int;

	/** Requests an inner size.

		The window manager may choose another size; `width` and `height` reflect the size it chose. A fullscreen or maximized window
		retains its size, and a page's canvas follows the page, so those fail.
		@param width  The width, in logical pixels.
		@param height  The height, in logical pixels.
		@param done  Optional. Called once the window has a size from the request.
		@param failed  Optional. Receives the reason the window wasn't resized.
		@return  False, without calling either, for a size under 1. */
	function requestSize(width:Int, height:Int, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Returns whether `requestPosition` and `requestDisplayIndex` can move the window.

		@return  False in a page, and where the compositor places windows (Wayland, XWayland). */
	function canMove():Bool;

	/** Gets the window's left edge on the desktop, in logical pixels.

		Natively it is 0 where the window can't move. In a page it is the browser window's left edge. */
	var x(get, never):Int;

	/** Gets the window's top edge on the desktop, in logical pixels.

		Natively it is 0 where the window can't move. In a page it is the browser window's top edge. */
	var y(get, never):Int;

	/** Requests the window's left and top edges on the desktop.

		`x` and `y` reflect where the window manager placed the window. Where the window can't move (`canMove`), or while it is
		fullscreen or maximized, it fails.
		@param x  The left edge, in logical pixels.
		@param y  The top edge, in logical pixels.
		@param done  Optional. Called once the window has moved, or was already there.
		@param failed  Optional. Receives the reason it didn't move.
		@return  True, because it always requests. */
	function requestPosition(x:Int, y:Int, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Returns whether `requestFullscreen` can submit a request.

		@return  True natively. In a page, whether the page may enter fullscreen. */
	function canFullscreen():Bool;

	/** Gets a value indicating whether the window is fullscreen now. In a page it indicates whether the canvas is. */
	var fullscreen(get, never):Bool;

	/** Requests fullscreen or a window.

		`fullscreen` reflects the result once the request completes. Natively the window manager applies it in its own time. A browser
		grants fullscreen only soon after a key press, click or tap. Without a recent one, the request waits for the player's next one.
		@param enabled  True for fullscreen, false for a window.
		@param done  Optional. Called once the window is fullscreen, or windowed, as requested.
		@param failed  Optional. Receives the reason when it is refused. The window is unchanged.
		@return  False, without calling either, where it can't request (`canFullscreen`). */
	function requestFullscreen(enabled:Bool, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Gets the way up the screen is locked for the application, as `requestOrientation` requested: `Any` when it isn't locked. A page
		loses it as it exits fullscreen, as browsers release the lock then; natively it is always `Any`. */
	var orientation(get, never):Orientation;

	/** Requests the screen to be locked one way up, or as the device is held.

		Only some browsers lock the screen. Chrome on Android does, but only in fullscreen, so the request belongs in
		`requestFullscreen`'s done. iOS Safari and desktops don't lock it. A game also displays "turn your device" when the shape is
		wrong. `orientation` reflects the result once the request completes.
		@param orientation  Landscape, Portrait, or Any to release a lock.
		@param done  Optional. Called once the screen is locked.
		@param failed  Optional. Receives the browser's reason when it refuses.
		@return  False, without calling either, where it can't request, which is natively. */
	function requestOrientation(orientation:Orientation, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Gets a value indicating whether the application displays the window. In a page it indicates whether the canvas is displayed.

		Whether the window is visible, because it isn't minimized and its tab isn't in the background, is reported by the `Shown`
		and `Hidden` events. */
	var visible(get, never):Bool;

	/** Requests displaying or hiding the window. In a page it displays or hides the canvas.

		`visible` reflects the result once the request completes: natively, once the window manager has displayed it.
		@param visible  True to display it.
		@param done  Optional. Called once the window is displayed, or hidden.
		@param failed  Optional. Receives the reason it wasn't.
		@return  True, because it always requests. */
	function requestVisible(visible:Bool, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Gets a value indicating whether the window occupies the desktop as the window manager maximizes it. It is false in a page. */
	var maximized(get, never):Bool;

	/** Requests the window maximized, or restored to its size from maximized or minimized.

		`maximized` reflects the result once the request completes. In a page, whose canvas the page sizes, it fails.
		@param maximized  True to maximize it, false to restore it.
		@param done  Optional. Called once the window is maximized, or restored.
		@param failed  Optional. Receives the reason it wasn't.
		@return  True, because it always requests. */
	function requestMaximized(maximized:Bool, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Gets a value indicating whether the window is minimized. It is false in a page; a tab in the background is `Hidden`. */
	var minimized(get, never):Bool;

	/** Requests the window minimized, or restored from minimized.

		`minimized` reflects the result once the request completes. In a page it fails.
		@param minimized  True to minimize it, false to restore it.
		@param done  Optional. Called once the window is minimized, or restored.
		@param failed  Optional. Receives the reason it wasn't.
		@return  True, because it always requests. */
	function requestMinimized(minimized:Bool, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Requests the window raised to the front with the keyboard. A window manager may only flash it. In a page the canvas receives the
		keyboard focus.

		`focused` reflects the result once the request completes.
		@param done  Optional. Called once the window, or in a page the canvas, has the keyboard.
		@param failed  Optional. Receives the reason it hasn't: natively the window manager retained it elsewhere.
		@return  True, because it always requests. */
	function requestFocus(?done:Void->Void, ?failed:String->Void):Bool;

	/** Sets the window's icon, which the desktop displays in its title bar and task bar. In a page it is the page's icon.

		@param width  The icon's width, in pixels.
		@param height  The icon's height.
		@param pixels  The icon's pixels: `width * height * 4` bytes of RGBA8, rows top first.
		@throws String  When the size isn't positive or the pixels are fewer than it requires. */
	function setIcon(width:Int, height:Int, pixels:Bytes):Void;

	/** Gets how opaque the window is, from 0 (clear) to 1. */
	var opacity(get, never):Float;

	/** Requests the window to be see-through. In a page it fades the canvas.

		`opacity` reflects the result once the request completes. A desktop without a compositor can't, and it fails.
		@param opacity  From 0 (clear) to 1 (opaque).
		@param done  Optional. Called once the window has the opacity.
		@param failed  Optional. Receives the reason it hasn't.
		@return  True, because it always requests. */
	function requestOpacity(opacity:Float, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Requests the smallest size the player can resize the window to; 0 by 0 to remove the limit. In a page it fails.

		@param width  The width, in logical pixels.
		@param height  The height.
		@param done  Optional. Called once the window has the limit.
		@param failed  Optional. Receives the reason it hasn't.
		@return  False, without calling either, for a size under 0. */
	function requestMinimumSize(width:Int, height:Int, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Requests the largest size the player can resize the window to; 0 by 0 to remove the limit. In a page it fails.

		@param width  The width, in logical pixels.
		@param height  The height.
		@param done  Optional. Called once the window has the limit.
		@param failed  Optional. Receives the reason it hasn't.
		@return  False, without calling either, for a size under 0. */
	function requestMaximumSize(width:Int, height:Int, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Gets the number of displays, at least 1. A page detects one display, the screen. */
	var displayCount(get, never):Int;

	/** Gets the index of the display containing the window. */
	var displayIndex(get, never):Int;

	/** Requests the window on another display.

		`displayIndex` reflects the result once the request completes. Where the window can't move (`canMove`), a display other than its
		own fails.
		@param displayIndex  The display, 0 to `displayCount` - 1.
		@param done  Optional. Called once the window is on the display.
		@param failed  Optional. Receives the reason it isn't.
		@return  False, without calling either, for an index out of range. */
	function requestDisplayIndex(displayIndex:Int, ?done:Void->Void, ?failed:String->Void):Bool;

	/** Returns a display's name.

		@param displayIndex  The display.
		@return  Its name, or "" for an index out of range. */
	function getDisplayName(displayIndex:Int):String;

	/** Returns a display's left edge on the desktop.

		@param displayIndex  The display.
		@return  The edge, in logical pixels, or 0 for an index out of range and in a page. */
	function getDisplayX(displayIndex:Int):Int;

	/** Returns a display's top edge on the desktop.

		@param displayIndex  The display.
		@return  The edge, in logical pixels, or 0 for an index out of range and in a page. */
	function getDisplayY(displayIndex:Int):Int;

	/** Returns a display's width.

		@param displayIndex  The display.
		@return  The width, in logical pixels, or 0 for an index out of range. */
	function getDisplayWidth(displayIndex:Int):Int;

	/** Returns a display's height.

		@param displayIndex  The display.
		@return  The height, in logical pixels, or 0 for an index out of range. */
	function getDisplayHeight(displayIndex:Int):Int;

	/** Returns how many times a second a display presents a new picture.

		@param displayIndex  The display, 0 to `displayCount` - 1.
		@return  The refresh rate in hertz, or 0 where it isn't known, as in a page. */
	function getDisplayRefreshRate(displayIndex:Int):Float;

	/** Gets or sets a value indicating whether presenting a frame waits for the display's refresh, which paces the owner's loop. A
		native window starts with the value it was opened with, true by default (`Sdl3WindowAdapterOptions.vsync`).

		False presents each frame as soon as it is drawn, and the frame may tear. Natively a change applies from the next frame presented.
		In a page it is always true and a change is ignored, as the browser paces the frames. */
	var vsync(get, set):Bool;

	/** Reads a file dropped on the window, one the last `FilesDropped` event counted.

		One of `read` or `failed` is called once, never during the call: natively at the next `IEvents.poll`, in a page once the browser
		has read it, or for an index that a drop didn't deliver or a file over `maxBytes`, at the next poll. Natively the file is read
		from where it is on disk then, so one moved or changed since the drop reads as it is then. In a page it is the File the browser
		delivered, retained until the next drop.
		@param fileIndex  The file, 0 to the event's count - 1.
		@param maxBytes  The largest file to read; a larger one fails.
		@param read  Receives the file's name, without its directory, and its bytes.
		@param failed  Receives why it can't be read: an index that a drop didn't deliver, a file over `maxBytes`, or the platform's
			reason. */
	function readDroppedFile(fileIndex:Int, maxBytes:Int, read:(name:String, bytes:Bytes) -> Void, failed:String->Void):Void;

	/** Returns whether `close` removes the window.

		A menu checks it before offering Quit.
		@return  True natively. False in a page, which a script can't close. */
	function canClose():Bool;

	/** Closes the window natively, and doesn't do anything in a page.

		`onClose` is called before the window closes. The application disposes the graphics drawing in the window before calling it, and
		ends its loop after it. */
	function close():Void;

	/** Gets or sets the function called once, as the window is removed for good. It defaults to null, which doesn't call anything.

		Natively it is called in `close`. In a page it is called at the pagehide of a page exiting for good, without a frame after it, so
		a file written there isn't retained: a browser discards a write that starts as its page exits. A page retained in the browser's
		back-forward cache isn't exiting, so it isn't called then, or when the browser later discards that page or a phone ends a tab in
		the background. A page doesn't receive `CloseRequested`, so this is a page's only end. */
	var onClose(default, set):Null<Void->Void>;
}
