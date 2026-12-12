# DomMouseAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/mouse/dom/DomMouseAdapter.hx`](../src/helix/platform/adapters/mouse/dom/DomMouseAdapter.hx), `import helix.platform.adapters.mouse.dom.DomMouseAdapter;`, implements `IMouse`

Provides `IMouse` in a browser page: the mouse's and a pen's buttons, moves and wheel over the canvas, in its framebuffer pixels.

The canvas retains a pressed mouse until it is released, so a drag out of it still arrives. Its context menu is prevented from displaying. The cursor is the canvas's CSS cursor, and the lock is the browser's pointer lock on the canvas.

```haxe
function new(options:DomMouseAdapterOptions)
var cursorVisible(get, set):Bool
var cursorShape(get, set):CursorShape
var locked(get, never):Bool
function requestLock(locked:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function canSetPosition():Bool
function setPosition(x:Float, y:Float):Bool
function dispose():Void
```

- `new`: Starts listening to the mouse over the canvas.
  - `options`: The events adapter its events are delivered by.
