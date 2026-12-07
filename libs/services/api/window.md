# helix.services.window

[Back to the library](README.md)

## Window

*class* in [`libs/services/src/helix/services/window/Window.hx`](../src/helix/services/window/Window.hx), `import helix.services.window.Window;`, implements `IPollable`

Provides the window as an application draws in it: a design size fitted to the window, fullscreen requested with the windowed size and place to return to, whether the window was resized, vsync, and the window preserved as it was between runs.

The application constructs one over the platform's window (`IWindow`) and `IEvents`, and calls `poll` once a frame. Without a design size, the design is the window's own logical size. With one, the design is centred in the window. The visible area (`visibleX` to `visibleHeight`, design pixels) is drawn into the viewport (`viewportX` to `viewportHeight`, framebuffer pixels, for `IGraphics.applyViewport`). The visible area is the design itself, or more around it where the fit grows it (`visibleX` and `visibleY` negative), or less where `Cover` cuts its edges off. The mouse's or a finger's framebuffer position is converted to design pixels with `toDesignX` and `toDesignY`. A HUD is laid out inside the safe area (`safeAreaX` to `safeAreaHeight`, design pixels), clear of a phone's notch and bars. The sizes, scales and viewport follow the window's framebuffer as it is when read, and a page's canvas resized between frames is detected before the next poll.

```haxe
var window = new Window(platformWindow, events, {designWidth: 320, designHeight: 180, fit: Keep, integerScale: true});
// each frame:
window.poll();
var x = window.toDesignX(mouse.x), y = window.toDesignY(mouse.y);
if (keyboard.isKeyPressed(F11)) window.requestFullscreen(!window.fullscreen);
```

```haxe
function new(window:IWindow, events:IEvents, ?options:WindowOptions)
var designWidth(default, null):Int
var designHeight(default, null):Int
var fit(default, null):WindowFit
var integerScale(default, null):Bool
function setDesignSize(width:Int, height:Int, fit:WindowFit, ?integerScale:Bool = false):Void
var visibleX(get, never):Float
var visibleY(get, never):Float
var visibleWidth(get, never):Float
var visibleHeight(get, never):Float
var scaleX(get, never):Float
var scaleY(get, never):Float
var viewportX(get, never):Int
var viewportY(get, never):Int
var viewportWidth(get, never):Int
var viewportHeight(get, never):Int
var safeAreaX(get, never):Float
var safeAreaY(get, never):Float
var safeAreaWidth(get, never):Float
var safeAreaHeight(get, never):Float
function toDesignX(x:Float):Float
function toDesignY(y:Float):Float
function toFramebufferX(x:Float):Float
function toFramebufferY(y:Float):Float
var resized(default, null):Bool
var fullscreen(get, never):Bool
function requestFullscreen(enabled:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var vsync(get, set):Bool
function remember(saves:Saves, ?key:String = "window"):Void
function poll():Void
```

- `new`: Creates the window over the platform's window, its design and fit as the options specify.
  - `window`: The platform's window.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `options`: Optional. The design size and how it fits. By default there isn't a design size.
- `designWidth`: Gets the design's width, in design pixels; 0 when there isn't one.
- `designHeight`: Gets the design's height, in design pixels; 0 when there isn't one.
- `fit`: Gets how the design fits the window.
- `integerScale`: Gets whether the design is scaled by a whole number (`WindowOptions.integerScale`).
- `setDesignSize`: Sets the design size and how it fits the window; 0 by 0 clears it.
  - `width`: The design's width, in design pixels.
  - `height`: The design's height.
  - `fit`: How it fits.
  - `integerScale`: Optional. Whether the design is scaled by a whole number, every design pixel a square block, all alike: the largest that fits, or under `Cover` the smallest that covers. A window smaller than the design displays the design smaller, not at a whole multiple. A fit growing the design grows it by whole design pixels, alike on both sides, and what is left is bars. `Stretch` ignores it. Defaults to false.
- `visibleX`: Gets the left edge of the visible area, in design pixels: 0 without a design and under `Keep` and `Stretch`, negative where the fit grows the design across, positive where `Cover` cuts its left edge off.
- `visibleY`: Gets the top edge of the visible area, in design pixels: negative where the fit grows the design down and up, positive where `Cover` cuts its top edge off.
- `visibleWidth`: Gets the visible area's width, in design pixels: the design's, wider where the fit grows it across, narrower where `Cover` cuts it, or the window's logical width without a design.
- `visibleHeight`: Gets the visible area's height, in design pixels: the design's, taller where the fit grows it, shorter where `Cover` cuts it, or the window's logical height without a design.
- `scaleX`: Gets the framebuffer pixels a design pixel spans across.
- `scaleY`: Gets the framebuffer pixels a design pixel spans down; `scaleX` unless the fit is `Stretch`.
- `viewportX`: Gets the left edge of the viewport, where the visible area is displayed, in framebuffer pixels.
- `viewportY`: Gets the top edge of the viewport, in framebuffer pixels from the top.
- `viewportWidth`: Gets the viewport's width, in framebuffer pixels.
- `viewportHeight`: Gets the viewport's height, in framebuffer pixels.
- `safeAreaX`: Gets the left edge of the safe area, in design pixels: where a HUD's left edge is placed.
  The safe area is the part of the window that isn't covered by any notch, rounded corner or system bar (`IWindow.safeAreaX`), here the part of it inside the visible area. On a desktop it is the whole visible area.
- `safeAreaY`: Gets the top edge of the safe area, in design pixels. `safeAreaX` describes the safe area.
- `safeAreaWidth`: Gets the safe area's width, in design pixels. `safeAreaX` describes the safe area.
- `safeAreaHeight`: Gets the safe area's height, in design pixels. `safeAreaX` describes the safe area.
- `toDesignX`: Returns where a framebuffer position across is in design pixels, as the mouse's or a finger's.
  - `x`: The position, in framebuffer pixels from the left.
  - returns: The position in design pixels; outside the visible area on a bar.
- `toDesignY`: Returns where a framebuffer position down is in design pixels.
  - `y`: The position, in framebuffer pixels from the top.
  - returns: The position in design pixels; outside the visible area on a bar.
- `toFramebufferX`: Returns where a design position across is on the framebuffer.
  - `x`: The position, in design pixels.
  - returns: The position, in framebuffer pixels from the left.
- `toFramebufferY`: Returns where a design position down is on the framebuffer.
  - `y`: The position, in design pixels.
  - returns: The position, in framebuffer pixels from the top.
- `resized`: Gets whether the window was resized this frame, by the player, the OS or a request.
- `fullscreen`: Gets whether the window is fullscreen now.
- `requestFullscreen`: Requests fullscreen or a window. Leaving fullscreen restores the size and place the window last had.
  - `enabled`: True for fullscreen, false for a window.
  - `done`: Optional. Called once it is granted.
  - `failed`: Optional. Receives the reason when it is refused.
  - returns: Whether the request was sent: false where the window can't be fullscreen.

  The result arrives later, at the lambdas, and `fullscreen` reflects it once the request completes.
- `vsync`: Gets or sets a value indicating whether presenting a frame waits for the display's refresh, which paces the loop (`IWindow.vsync`). It starts as the platform's window was opened, true by default. False presents each frame as soon as it is drawn, and the frame may tear. In a page it is always true, as the browser paces the frames.
- `remember`: Preserves the window's size, place and fullscreen between runs, in the saves under a key: what was stored is requested now, and what changes is stored as it does. The saves aren't required to have been read: what was stored is requested once they are.
  - `saves`: The saves.
  - `key`: Optional. The key it is stored under. Defaults to "window".
- `poll`: Reads the events the last `IEvents.poll` delivered: whether the window was resized; the size and place it has while windowed, and returning to them as it leaves fullscreen; the fit; and what `remember` stores. Call it once a frame.

## WindowFit

*abstract* in [`libs/services/src/helix/services/window/WindowFit.hx`](../src/helix/services/window/WindowFit.hx), `import helix.services.window.WindowFit;`

Specifies how `Window` fits its design size to the window. The design is centred in the window under each, and its scale is a whole number when `Window.integerScale` is set.

- `WindowFit.Keep`: Scaled as large as it fits whole, preserving its shape; bars occupy the rest.
- `WindowFit.KeepWidth`: Scaled as `Keep` is, then grown down and up to fill a window taller than the design, so more of the world is displayed above and below; bars beside it on a wider window.
- `WindowFit.KeepHeight`: Scaled as `Keep` is, then grown across to fill a window wider than the design, so more of the world is displayed beside it; bars above and below on a taller window.
- `WindowFit.Expand`: Scaled as `Keep` is, then grown on its short side to fill the window, so more of the world is displayed on a wider or taller window and there aren't any bars.
- `WindowFit.Cover`: Scaled as small as covers the window, preserving its shape; the design's edges past the window are cut off, and there aren't any bars.
- `WindowFit.Stretch`: Scaled to fill the window, its shape stretched to the window's.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Keep, KeepWidth): what Std.string, interpolation and trace show.

## WindowOptions

*class* in [`libs/services/src/helix/services/window/WindowOptions.hx`](../src/helix/services/window/WindowOptions.hx), `import helix.services.window.WindowOptions;`

Represents how `Window` starts: its design size and how it fits the window.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?designWidth:Int, ?designHeight:Int, ?fit:WindowFit, ?integerScale:Bool}
```

```haxe
final designWidth:Int = 0
final designHeight:Int = 0
final fit:WindowFit = Keep
final integerScale:Bool = false
```

- `designWidth`: Gets the design's width, in design pixels; 0, the default, when there isn't one: the window's own logical size.
- `designHeight`: Gets the design's height, in design pixels; 0, the default, when there isn't one.
- `fit`: Gets how the design fits the window. Defaults to `Keep`.
- `integerScale`: Gets whether the design is scaled by a whole number, every design pixel a square block of framebuffer pixels, all alike, for pixel art. Defaults to false.
