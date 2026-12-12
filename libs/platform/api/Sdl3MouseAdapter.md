# Sdl3MouseAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapter.hx`](../src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapter.hx), `import helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapter;`, implements `IMouse`

Provides `IMouse` on SDL3, natively: the mouse's and a pen's buttons, moves and wheel over the window, in framebuffer pixels. SDL's mouse generated from a touch is passed over. The cursor is SDL's system cursor of each shape, and the lock is SDL's relative mouse mode, resolved at the next `Sdl3EventsAdapter` poll.

```haxe
function new(options:Sdl3MouseAdapterOptions)
var cursorVisible(get, set):Bool
var cursorShape(get, set):CursorShape
var locked(get, never):Bool
function requestLock(locked:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function canSetPosition():Bool
function setPosition(x:Float, y:Float):Bool
function dispose():Void
```

- `new`: Enables SDL's mouse events.
  - `options`: The events adapter its events are delivered by.
