# ITilt

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/ITilt.hx`](../src/helix/platform/ITilt.hx), `import helix.platform.ITilt;`

Defines the device's tilt: `Tilt` and `TiltState` in `IEvents.events` once access is requested.

Its adapter is constructed over the events adapter, whose `poll` delivers its events and calls the request's callbacks.

```haxe
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
function dispose():Void
```

- `requestAccess`: Requests the device's motion sensor, whose readings then arrive as `Tilt` events.
  - `done`: Optional. Called once readings arrive.
  - `failed`: Optional. Receives why readings won't arrive: permission was refused, the page isn't secure (not HTTPS), or the browser doesn't read orientation.
  - returns: False, reporting `Unavailable` without calling either, where the tilt can't be read at all.

  A page may require permission, which is requested at the next tap. `TiltState` events report each change: WaitingForTap while a tap is awaited, Starting until the first reading, then On. A game displays "tap to allow tilt" while the tilt waits for a tap. A reading that arrives after the tilt was reported unavailable enables it, as a phone's sensor may start late.
- `releaseAccess`: Stops the readings. A permission granted stays granted, so a later `requestAccess` usually starts without requesting it again.
- `dispose`: Stops the readings and any request still waiting.
