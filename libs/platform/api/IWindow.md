# IWindow

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IWindow.hx`](../src/helix/platform/IWindow.hx), `import helix.platform.IWindow;`

Defines the window an application draws in, with its title, size, position, fullscreen, visibility and displays.

In a page the window is the page. Its title is the document's and its size is the viewport's, while fullscreen and visibility apply to the canvas. Sizes are in logical pixels unless they are named as framebuffer pixels.

A request is for something the platform may refuse, or grant later. One of its `done` or `failed` is called once, never during the call: `done` once the window reflects it, and `failed` with the reason where it isn't fulfilled. Natively the result arrives at a later `IEvents.poll`, and a request the window manager ignores fails after a second. In a page, what a page can't perform fails at the next `IEvents.poll`. A request returns false, without calling either, only where its doc specifies. A `can` method indicates whether to offer it at all.

The window doesn't report anything by itself. What happens to it, such as being resized, focused, minimized or requested to close, arrives as events from `IEvents.poll`.

```haxe
var framebufferWidth(get, never):Int
var framebufferHeight(get, never):Int
var pixelRatio(get, never):Float
var focused(get, never):Bool
var title(get, set):String
var width(get, never):Int
var height(get, never):Int
var safeAreaX(get, never):Int
var safeAreaY(get, never):Int
var safeAreaWidth(get, never):Int
var safeAreaHeight(get, never):Int
function requestSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function canMove():Bool
var x(get, never):Int
var y(get, never):Int
function requestPosition(x:Int, y:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function canFullscreen():Bool
var fullscreen(get, never):Bool
function requestFullscreen(enabled:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var orientation(get, never):Orientation
function requestOrientation(orientation:Orientation, ?done:() -> Void, ?failed:String -> Void):Bool
var visible(get, never):Bool
function requestVisible(visible:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var maximized(get, never):Bool
function requestMaximized(maximized:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var minimized(get, never):Bool
function requestMinimized(minimized:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function requestFocus(?done:() -> Void, ?failed:String -> Void):Bool
function setIcon(width:Int, height:Int, pixels:haxe.io.Bytes):Void
var opacity(get, never):Float
function requestOpacity(opacity:Float, ?done:() -> Void, ?failed:String -> Void):Bool
function requestMinimumSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function requestMaximumSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
var displayCount(get, never):Int
var displayIndex(get, never):Int
function requestDisplayIndex(displayIndex:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function getDisplayName(displayIndex:Int):String
function getDisplayX(displayIndex:Int):Int
function getDisplayY(displayIndex:Int):Int
function getDisplayWidth(displayIndex:Int):Int
function getDisplayHeight(displayIndex:Int):Int
function getDisplayRefreshRate(displayIndex:Int):Float
var vsync(get, set):Bool
function readDroppedFile(fileIndex:Int, maxBytes:Int, read:(name:String, bytes:haxe.io.Bytes) -> Void, failed:String -> Void):Void
function canClose():Bool
function close():Void
var onClose(default, set):Null<() -> Void>
```

- `framebufferWidth`: Gets the drawable area's width, in framebuffer pixels.
- `framebufferHeight`: Gets the drawable area's height, in framebuffer pixels.
- `pixelRatio`: Gets the number of framebuffer pixels per logical pixel.
- `focused`: Gets a value indicating whether the window has the keyboard, as of the last `IEvents.poll`.
- `title`: Gets or sets the title bar's text. In a page it is the document's title.
- `width`: Gets the window's inner width, in logical pixels. In a page it is the viewport's width.
- `height`: Gets the window's inner height, in logical pixels. In a page it is the viewport's height.
- `safeAreaX`: Gets the left edge of the safe area, in logical pixels from the window's left.
  The safe area is the part of the window that a notch, rounded corner or system bar doesn't cover, where a HUD and buttons are placed; the window's whole inside where the window isn't covered, as on a desktop. Natively it is SDL's (`SDL_GetWindowSafeArea`). In a page it is the viewport less CSS's `env(safe-area-inset-*)`, which a browser reports only to a page whose viewport meta tag has `viewport-fit=cover` (`<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">`): without it the browser confines the page to the safe area itself, and the safe area is the whole viewport.
- `safeAreaY`: Gets the top edge of the safe area, in logical pixels from the window's top. `safeAreaX` describes the safe area.
- `safeAreaWidth`: Gets the safe area's width, in logical pixels. `safeAreaX` describes the safe area.
- `safeAreaHeight`: Gets the safe area's height, in logical pixels. `safeAreaX` describes the safe area.
- `requestSize`: Requests an inner size.
  - `width`: The width, in logical pixels.
  - `height`: The height, in logical pixels.
  - `done`: Optional. Called once the window has a size from the request.
  - `failed`: Optional. Receives the reason the window wasn't resized.
  - returns: False, without calling either, for a size under 1.

  The window manager may choose another size; `width` and `height` reflect the size it chose. A fullscreen or maximized window retains its size, and a page's canvas follows the page, so those fail.
- `canMove`: Returns whether `requestPosition` and `requestDisplayIndex` can move the window.
  - returns: False in a page, and where the compositor places windows (Wayland, XWayland).
- `x`: Gets the window's left edge on the desktop, in logical pixels.
  Natively it is 0 where the window can't move. In a page it is the browser window's left edge.
- `y`: Gets the window's top edge on the desktop, in logical pixels.
  Natively it is 0 where the window can't move. In a page it is the browser window's top edge.
- `requestPosition`: Requests the window's left and top edges on the desktop.
  - `x`: The left edge, in logical pixels.
  - `y`: The top edge, in logical pixels.
  - `done`: Optional. Called once the window has moved, or was already there.
  - `failed`: Optional. Receives the reason it didn't move.
  - returns: True, because it always requests.

  `x` and `y` reflect where the window manager placed the window. Where the window can't move (`canMove`), or while it is fullscreen or maximized, it fails.
- `canFullscreen`: Returns whether `requestFullscreen` can submit a request.
  - returns: True natively. In a page, whether the page may enter fullscreen.
- `fullscreen`: Gets a value indicating whether the window is fullscreen now. In a page it indicates whether the canvas is.
- `requestFullscreen`: Requests fullscreen or a window.
  - `enabled`: True for fullscreen, false for a window.
  - `done`: Optional. Called once the window is fullscreen, or windowed, as requested.
  - `failed`: Optional. Receives the reason when it is refused. The window is unchanged.
  - returns: False, without calling either, where it can't request (`canFullscreen`).

  `fullscreen` reflects the result once the request completes. Natively the window manager applies it in its own time. A browser grants fullscreen only soon after a key press, click or tap. Without a recent one, the request waits for the next.
- `orientation`: Gets the way up the screen is locked for the application, as `requestOrientation` requested: `Any` when it isn't locked. A page loses it as it exits fullscreen, as browsers release the lock then; natively it is always `Any`.
- `requestOrientation`: Requests the screen to be locked one way up, or as the device is held.
  - `orientation`: Landscape, Portrait, or Any to release a lock.
  - `done`: Optional. Called once the screen is locked.
  - `failed`: Optional. Receives the browser's reason when it refuses.
  - returns: False, without calling either, where it can't request, which is natively.

  Only some browsers lock the screen. Chrome on Android does, but only in fullscreen, so the request belongs in `requestFullscreen`'s done. iOS Safari and desktops don't lock it. A game also displays "turn your device" when the shape is wrong. `orientation` reflects the result once the request completes.
- `visible`: Gets a value indicating whether the application displays the window. In a page it indicates whether the canvas is displayed.
  Whether the window is visible, because it isn't minimized and its tab isn't in the background, is reported by the `Shown` and `Hidden` events.
- `requestVisible`: Requests displaying or hiding the window. In a page it displays or hides the canvas.
  - `visible`: True to display it.
  - `done`: Optional. Called once the window is displayed, or hidden.
  - `failed`: Optional. Receives the reason it wasn't.
  - returns: True, because it always requests.

  `visible` reflects the result once the request completes: natively, once the window manager has displayed it.
- `maximized`: Gets a value indicating whether the window occupies the desktop as the window manager maximizes it. It is false in a page.
- `requestMaximized`: Requests the window maximized, or restored to its size from maximized or minimized.
  - `maximized`: True to maximize it, false to restore it.
  - `done`: Optional. Called once the window is maximized, or restored.
  - `failed`: Optional. Receives the reason it wasn't.
  - returns: True, because it always requests.

  `maximized` reflects the result once the request completes. In a page, whose canvas the page sizes, it fails.
- `minimized`: Gets a value indicating whether the window is minimized. It is false in a page; a tab in the background is `Hidden`.
- `requestMinimized`: Requests the window minimized, or restored from minimized.
  - `minimized`: True to minimize it, false to restore it.
  - `done`: Optional. Called once the window is minimized, or restored.
  - `failed`: Optional. Receives the reason it wasn't.
  - returns: True, because it always requests.

  `minimized` reflects the result once the request completes. In a page it fails.
- `requestFocus`: Requests the window raised to the front with the keyboard. A window manager may only flash it. In a page the canvas receives the keyboard focus.
  - `done`: Optional. Called once the window, or in a page the canvas, has the keyboard.
  - `failed`: Optional. Receives the reason it hasn't: natively the window manager retained it elsewhere.
  - returns: True, because it always requests.

  `focused` reflects the result once the request completes.
- `setIcon`: Sets the window's icon, which the desktop displays in its title bar and task bar. In a page it is the page's icon.
  - `width`: The icon's width, in pixels.
  - `height`: The icon's height.
  - `pixels`: The icon's pixels: `width * height * 4` bytes of RGBA8, rows top first.
  - throws `String`: When the size isn't positive or the pixels are fewer than it requires.
- `opacity`: Gets how opaque the window is, from 0 (clear) to 1.
- `requestOpacity`: Requests the window to be see-through. In a page it fades the canvas.
  - `opacity`: From 0 (clear) to 1 (opaque).
  - `done`: Optional. Called once the window has the opacity.
  - `failed`: Optional. Receives the reason it hasn't.
  - returns: True, because it always requests.

  `opacity` reflects the result once the request completes. A desktop without a compositor can't, and it fails.
- `requestMinimumSize`: Requests the smallest size the window can be resized to; 0 by 0 to remove the limit. In a page it fails.
  - `width`: The width, in logical pixels.
  - `height`: The height.
  - `done`: Optional. Called once the window has the limit.
  - `failed`: Optional. Receives the reason it hasn't.
  - returns: False, without calling either, for a size under 0.
- `requestMaximumSize`: Requests the largest size the window can be resized to; 0 by 0 to remove the limit. In a page it fails.
  - `width`: The width, in logical pixels.
  - `height`: The height.
  - `done`: Optional. Called once the window has the limit.
  - `failed`: Optional. Receives the reason it hasn't.
  - returns: False, without calling either, for a size under 0.
- `displayCount`: Gets the number of displays, at least 1. A page detects one display, the screen.
- `displayIndex`: Gets the index of the display containing the window.
- `requestDisplayIndex`: Requests the window on another display.
  - `displayIndex`: The display, 0 to `displayCount` - 1.
  - `done`: Optional. Called once the window is on the display.
  - `failed`: Optional. Receives the reason it isn't.
  - returns: False, without calling either, for an index out of range.

  `displayIndex` reflects the result once the request completes. Where the window can't move (`canMove`), a display other than its own fails.
- `getDisplayName`: Returns a display's name.
  - `displayIndex`: The display.
  - returns: Its name, or "" for an index out of range.
- `getDisplayX`: Returns a display's left edge on the desktop.
  - `displayIndex`: The display.
  - returns: The edge, in logical pixels, or 0 for an index out of range and in a page.
- `getDisplayY`: Returns a display's top edge on the desktop.
  - `displayIndex`: The display.
  - returns: The edge, in logical pixels, or 0 for an index out of range and in a page.
- `getDisplayWidth`: Returns a display's width.
  - `displayIndex`: The display.
  - returns: The width, in logical pixels, or 0 for an index out of range.
- `getDisplayHeight`: Returns a display's height.
  - `displayIndex`: The display.
  - returns: The height, in logical pixels, or 0 for an index out of range.
- `getDisplayRefreshRate`: Returns how many times a second a display presents a new picture.
  - `displayIndex`: The display, 0 to `displayCount` - 1.
  - returns: The refresh rate in hertz, or 0 where it isn't known, as in a page.
- `vsync`: Gets or sets a value indicating whether presenting a frame waits for the display's refresh, which paces the owner's loop. A native window starts with the value it was opened with, true by default (`Sdl3WindowAdapterOptions.vsync`).
  False presents each frame as soon as it is drawn, and the frame may tear. Natively a change applies from the next frame presented. In a page it is always true and a change is ignored, as the browser paces the frames.
- `readDroppedFile`: Reads a file dropped on the window, one the last `FilesDropped` event counted.
  - `fileIndex`: The file, 0 to the event's count - 1.
  - `maxBytes`: The largest file to read; a larger one fails.
  - `read`: Receives the file's name, without its directory, and its bytes.
  - `failed`: Receives why it can't be read: an index that a drop didn't deliver, a file over `maxBytes`, or the platform's reason.

  One of `read` or `failed` is called once, never during the call: natively at the next `IEvents.poll`, in a page once the browser has read it, or for an index that a drop didn't deliver or a file over `maxBytes`, at the next poll. Natively the file is read from where it is on disk then, so one moved or changed since the drop reads as it is then. In a page it is the File the browser delivered, retained until the next drop.
- `canClose`: Returns whether `close` removes the window.
  - returns: True natively. False in a page, which a script can't close.

  A menu checks it before offering Quit.
- `close`: Closes the window natively, and doesn't do anything in a page.
  `onClose` is called before the window closes. The application disposes the graphics drawing in the window before calling it, and ends its loop after it.
- `onClose`: Gets or sets the function called once, as the window is removed for good. It defaults to null, which doesn't call anything.
  Natively it is called in `close`. In a page it is called at the pagehide of a page exiting for good, without a frame after it, so a file written there isn't retained: a browser discards a write that starts as its page exits. A page retained in the browser's back-forward cache isn't exiting, so it isn't called then, or when the browser later discards that page or a phone ends a tab in the background. A page doesn't receive `CloseRequested`, so this is a page's only end.
