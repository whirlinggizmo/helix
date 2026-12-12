# Sdl3WindowAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapter.hx`](../src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapter.hx), `import helix.platform.adapters.window.sdl3.Sdl3WindowAdapter;`, implements `IWindow`

Provides `IWindow` on an SDL3 window, natively.

The window opens with the adapter, before the graphics adapter that draws in it. A request completes at a later `Sdl3EventsAdapter` poll, as SDL reports the window's matching event, or fails after a second without one: SDL doesn't report anything when the window manager ignores a request. Moves are refused where the compositor places windows (Wayland, XWayland); orientation is a page's alone. A dropped file is read from its path at the next poll.

```haxe
function new(options:Sdl3WindowAdapterOptions)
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
function getDisplayRefreshRate(displayIndex:Int):Float
var displayCount(get, never):Int
var displayIndex(get, never):Int
function requestDisplayIndex(displayIndex:Int, ?done:() -> Void, ?failed:String -> Void):Bool
var vsync(get, set):Bool
function getDisplayName(displayIndex:Int):String
function getDisplayX(displayIndex:Int):Int
function getDisplayY(displayIndex:Int):Int
function getDisplayWidth(displayIndex:Int):Int
function getDisplayHeight(displayIndex:Int):Int
function readDroppedFile(fileIndex:Int, maxBytes:Int, read:(name:String, bytes:haxe.io.Bytes) -> Void, failed:String -> Void):Void
function canClose():Bool
function close():Void
var onClose(default, set):Null<() -> Void>
```

- `new`: Opens the application's window.
  - `options`: The graphics adapter it is for, its samples, whether presenting waits for the display as it opens, and whether it is transparent.
  - throws `String`: SDL or the window can't be had.
