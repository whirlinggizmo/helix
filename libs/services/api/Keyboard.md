# Keyboard

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Keyboard.hx`](../src/helix/services/input/Keyboard.hx), `import helix.services.input.Keyboard;`, implements `IActionDevice`, `IPollable`
Types of other libraries it names: [`import helix.platform.IEvents;`](../../platform/api/IEvents.md), [`import helix.platform.IKeyboard;`](../../platform/api/IKeyboard.md), [`import helix.platform.Key;`](../../platform/api/Key.md).


Provides the keyboard as state: what is down, what was pressed or released this frame, which keys the OS repeated, and the text typed.

The application constructs one over its `IEvents` and its `IKeyboard`, and calls `poll` once a frame. The state then remains unchanged until the next poll. `poll` reads the events the last `IEvents.poll` delivered, so the two may be polled in either order. When the keyboard is polled first, it is a frame behind. "Pressed" is true for the frame a key is pressed, once per press however long it remains down.

```haxe
var keyboard = new Keyboard(events, keyboardAdapter);
// each frame:
keyboard.poll();
if (keyboard.isKeyPressed(Space)) jump();
```

```haxe
function new(events:IEvents, keyboard:IKeyboard)
final pressedKeys:Array<Key>
var text(default, null):String
var textInput(get, set):Bool
function poll():Void
function isKeyDown(key:Key):Bool
function isKeyPressed(key:Key):Bool
function isKeyReleased(key:Key):Bool
function isKeyRepeated(key:Key):Bool
```

- `new`: Creates the keyboard over the platform's events and keyboard, with every key up.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `keyboard`: The platform's keyboard, whose keys those events report.
- `pressedKeys`: Gets the keys that were pressed this frame, in the order they were pressed; a key the OS repeats isn't among them again. The array is reused by the next poll.
- `text`: Gets the text typed this frame, in the order it was, while `textInput` is on; "" otherwise.
- `textInput`: Gets or sets whether typed text arrives in `text`. A phone displays its keyboard while it is on. Defaults to false.
- `poll`: Reads the events the last `IEvents.poll` delivered. Call it once a frame. When the window loses focus, every key that is down is released.
- `isKeyDown`: Returns whether a key is down.
  - `key`: The key.
  - returns: True from the frame it was pressed until the frame it was released.
- `isKeyPressed`: Returns whether a key was pressed this frame.
  - `key`: The key.
  - returns: True for that frame alone. A key the OS repeats while it is down isn't pressed again.
- `isKeyReleased`: Returns whether a key was released this frame.
  - `key`: The key.
  - returns: True for that frame alone.
- `isKeyRepeated`: Returns whether the OS repeated a key that is down this frame, as it does after a moment, at its own rate.
  - `key`: The key.
  - returns: True for the frames it repeated.
