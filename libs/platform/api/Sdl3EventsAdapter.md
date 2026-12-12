# Sdl3EventsAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/events/sdl3/Sdl3EventsAdapter.hx`](../src/helix/platform/adapters/events/sdl3/Sdl3EventsAdapter.hx), `import helix.platform.adapters.events.sdl3.Sdl3EventsAdapter;`, implements `IEvents`

Provides `IEvents` on SDL3, natively: its one queue drained at each poll, after which the window's requests, the mouse's lock and the clipboard's requests complete.

The window must be open (`Sdl3WindowAdapter`) before the first poll. SDL's events for a device are disabled until its adapter is constructed over this one (`Sdl3KeyboardAdapter`, `Sdl3MouseAdapter`, `Sdl3TouchAdapter`, `Sdl3GamepadsAdapter`), except a key, a mouse button and a finger lifting, which stay enabled until the first press has arrived.

```haxe
function new()
var unlocked(get, never):Bool
function poll():Void
var events(get, never):Array<Event>
function wait(timeout:Float):Void
function dispose():Void
```

- `new`: Sets up SDL's events, with each device's events not yet requested.
