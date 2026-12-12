# ITouch

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/ITouch.hx`](../src/helix/platform/ITouch.hx), `import helix.platform.ITouch;`

Defines touch: `TouchDown`, `TouchMove` and `TouchUp` in `IEvents.events` while it exists.

Its adapter is constructed over the events adapter, whose `poll` delivers its events. A finger is never reported as the mouse, and a trackpad's fingers aren't touch.

```haxe
var available(get, never):Bool
function dispose():Void
```

- `available`: Gets a value indicating whether the device has touch. A trackpad isn't touch.
- `dispose`: Stops listening to touch.
