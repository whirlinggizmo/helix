# DomWindowAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/window/dom/DomWindowAdapter.hx`](../src/helix/platform/adapters/window/dom/DomWindowAdapter.hx), `import helix.platform.adapters.window.dom.DomWindowAdapter;`, implements `IWindow`

Provides `IWindow` in a browser page: the page is the window.

Its title is the document's, its size the canvas's box on the page (the viewport's where the page doesn't size it), and fullscreen and visibility are the canvas's, whose drawing buffer follows that box at the ratio the options choose: the canvas's logical size until `highDpi` is set, then the device's pixel ratio times it. A page can't move, size, maximize or minimize its window, choose a display, or close; it detects one display, the screen. Those requests fail at the next `DomEventsAdapter` poll, stating so, and what a page can do completes there too; fullscreen and the orientation complete as the browser does. A dropped file is the File the canvas's drop delivered, read later.

```haxe
function new(options:DomWindowAdapterOptions)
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
var orientation(get, never):Orientation
function requestOrientation(orientation:Orientation, ?done:() -> Void, ?failed:String -> Void):Bool
function canFullscreen():Bool
var fullscreen(get, never):Bool
function requestFullscreen(enabled:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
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
var visible(get, never):Bool
function requestVisible(visible:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var vsync(get, set):Bool
var displayCount(get, never):Int
var displayIndex(get, never):Int
function requestDisplayIndex(displayIndex:Int, ?done:() -> Void, ?failed:String -> Void):Bool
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

- `new`: Creates the page's window over the canvas the application draws in, sizing its drawing buffer to the canvas's box at the ratio chosen.
  - `options`: The canvas's id, and whether it draws at the device's pixel ratio.
  - throws `String`: The page doesn't have a canvas with that id.
