# DomKeyboardAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapter.hx`](../src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapter.hx), `import helix.platform.adapters.keyboard.dom.DomKeyboardAdapter;`, implements `IKeyboard`

Provides `IKeyboard` in a browser page: keys and typed text from the window.

A key still down when the page loses the keyboard arrives as a `KeyUp` just before `FocusLost`, as a page doesn't receive a keyup for a key released while it hasn't the keyboard. The page retains its own shortcuts (with Ctrl, Meta or Alt) and the function keys; the application receives the rest.

```haxe
function new(options:DomKeyboardAdapterOptions)
var textInput(get, set):Bool
function dispose():Void
```

- `new`: Starts listening to the keyboard.
  - `options`: The events adapter its events are delivered by.
- `textInput`: Gets or sets whether typed text arrives. A computer's keys type while it is on; a phone doesn't display a keyboard, which requires a focused input element.
