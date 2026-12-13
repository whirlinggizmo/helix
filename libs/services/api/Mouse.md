# Mouse

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Mouse.hx`](../src/helix/services/input/Mouse.hx), `import helix.services.input.Mouse;`, implements `IActionDevice`, `IPollable`
Types of other libraries it names: [`import helix.platform.IEvents;`](../../platform/api/IEvents.md), [`import helix.platform.IMouse;`](../../platform/api/IMouse.md), [`import helix.platform.MouseButton;`](../../platform/api/MouseButton.md).


Provides the mouse as state: where it is, its wheel, and which buttons are down, or were pressed or released this frame.

The application constructs one over its `IEvents` and its `IMouse`, and calls `poll` once a frame, as `Keyboard` is. "Pressed" is true for the frame a button is pressed.

```haxe
var mouse = new Mouse(events, mouseAdapter);
// each frame:
mouse.poll();
if (mouse.isButtonPressed(Left)) fire(mouse.x, mouse.y);
```

```haxe
function new(events:IEvents, mouse:IMouse)
var x(default, null):Float
var y(default, null):Float
var wheelX(default, null):Float
var wheelY(default, null):Float
function poll():Void
function isButtonDown(button:MouseButton):Bool
function isButtonPressed(button:MouseButton):Bool
function isButtonReleased(button:MouseButton):Bool
```

- `new`: Creates the mouse over the platform's events and mouse, with every button up.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `mouse`: The platform's mouse, whose buttons and moves those events report.
- `x`: Gets the mouse's distance from the window's left edge, in framebuffer pixels, where it last was over the window.
- `y`: Gets the mouse's distance from the window's top edge, in framebuffer pixels, where it last was over the window.
- `wheelX`: Gets how far the wheel turned this frame, in notches, right positive.
- `wheelY`: Gets how far the wheel turned this frame, in notches, away from the player positive.
- `poll`: Reads the events the last `IEvents.poll` delivered. Call it once a frame. When the window loses focus, every button that is down is released.
- `isButtonDown`: Returns whether a button is down.
  - `button`: The button.
  - returns: True from the frame it was pressed until the frame it was released.
- `isButtonPressed`: Returns whether a button was pressed this frame.
  - `button`: The button.
  - returns: True for that frame alone.
- `isButtonReleased`: Returns whether a button was released this frame.
  - `button`: The button.
  - returns: True for that frame alone.
