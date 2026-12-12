# Sdl3KeyboardAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapter.hx`](../src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapter.hx), `import helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapter;`, implements `IKeyboard`

Provides `IKeyboard` on SDL3, natively: keys by their physical position, and typed text through SDL's text input.

SDL releases each key still down as the window loses the keyboard, so its `KeyUp` arrives.

```haxe
function new(options:Sdl3KeyboardAdapterOptions)
var textInput(get, set):Bool
function dispose():Void
```

- `new`: Enables SDL's keyboard events.
  - `options`: The events adapter its events are delivered by.
- `textInput`: Gets or sets whether typed text arrives. While it is on, SDL's text input is started on the window: a phone displays its keyboard, and Windows with a gamepad plugged in may display its touch keyboard.
