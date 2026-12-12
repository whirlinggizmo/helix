# IMouse

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IMouse.hx`](../src/helix/platform/IMouse.hx), `import helix.platform.IMouse;`

Defines the mouse: `MouseMove`, `MouseDown`, `MouseUp`, `MouseLeave` and `Wheel` in `IEvents.events` while it exists, and the cursor over the canvas or window.

Its adapter is constructed over the events adapter, whose `poll` delivers its events. A pen counts as the mouse.

```haxe
var cursorVisible(get, set):Bool
var cursorShape(get, set):CursorShape
var locked(get, never):Bool
function requestLock(locked:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function canSetPosition():Bool
function setPosition(x:Float, y:Float):Bool
function dispose():Void
```

- `cursorVisible`: Gets or sets whether the cursor is displayed over the canvas or window. Defaults to true. A locked mouse's cursor is hidden either way.
- `cursorShape`: Gets or sets the cursor's shape while it is displayed. Defaults to `Arrow`.
- `locked`: Gets whether the mouse is locked: its cursor hidden and fixed in place, while its moves continue arriving. A locked mouse's `MouseMove` positions continue from where it was locked, by each move, past the canvas's or window's edges.
- `requestLock`: Requests the mouse locked, for looking around with it, or released.
  - `locked`: True to lock it, false to release it.
  - `done`: Optional. Called once it is granted.
  - `failed`: Optional. Receives the reason when it is refused.
  - returns: Whether the request was submitted: false where the mouse can't be locked.

  One of `done` or `failed` is called once, never during the call, and `locked` reflects the result from then. Natively the result arrives at the next `IEvents.poll`. A page locks only soon after a key press, click or tap; without one, it requests the lock at the next. In a page, Escape releases it too.
- `canSetPosition`: Returns whether `setPosition` can move the cursor. It is false in a page, where the browser doesn't allow an application to move it.
- `setPosition`: Moves the cursor to a place over the canvas or window, and a `MouseMove` there arrives at the next poll.
  - `x`: The place across, in framebuffer pixels from the left.
  - `y`: The place down, in framebuffer pixels from the top.
  - returns: Whether it moved: false where it can't (`canSetPosition`).
- `dispose`: Stops listening to the mouse, and displays the cursor as the system has it.
