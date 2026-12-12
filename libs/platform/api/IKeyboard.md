# IKeyboard

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IKeyboard.hx`](../src/helix/platform/IKeyboard.hx), `import helix.platform.IKeyboard;`

Defines the keyboard: `KeyDown`, `KeyUp` and `Text` in `IEvents.events` while it exists.

Its adapter is constructed over the events adapter, whose `poll` delivers its events.

```haxe
var textInput(get, set):Bool
function dispose():Void
```

- `textInput`: Gets or sets whether typed text arrives, as `Text` events. A phone displays its keyboard while it is on. Defaults to false.
- `dispose`: Stops listening to the keyboard.
