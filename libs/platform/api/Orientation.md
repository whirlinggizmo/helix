# Orientation

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Orientation.hx`](../src/helix/platform/Orientation.hx), `import helix.platform.Orientation;`

Specifies which way up a game requests the screen to be (`IWindow.requestOrientation`).

- `Orientation.Any`: As the device is held, with any lock released.
- `Orientation.Landscape`: Wider than tall, with the long side across.
- `Orientation.Portrait`: Taller than wide, as a phone held upright.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Any, Landscape): what Std.string, interpolation and trace show.
