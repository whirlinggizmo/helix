# Tilt

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Tilt.hx`](../src/helix/services/input/Tilt.hx), `import helix.services.input.Tilt;`, implements `IActionDevice`, `IPollable`
Types of other libraries it names: [`import helix.platform.IEvents;`](../../platform/api/IEvents.md), [`import helix.platform.ITilt;`](../../platform/api/ITilt.md), [`import helix.platform.TiltStatus;`](../../platform/api/TiltStatus.md).


Provides the device's tilt, from level and turned with the screen, for a game steered by tilting a phone or a tablet.

The application constructs one over its `IEvents` and its `ITilt`, calls `requestAccess`, and calls `poll` once a frame, as `Keyboard` is. A page may require permission, requested at the next tap, so a game requests access before the tap that starts play. Level is measured once the device remains steady, and the tilt reads 0 until then (`calibrating`). Natively it is unavailable.

```haxe
var tilt = new Tilt(events, tiltAdapter);
tilt.requestAccess(() -> trace("tilt on"), why -> trace(why));
// each frame:
tilt.poll();
x += speed * tilt.getAxis(X) * time.delta;
```

```haxe
function new(events:IEvents, tilt:ITilt)
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
var status(default, null):TiltStatus
var calibrating(default, null):Bool
var ready(get, never):Bool
function calibrate():Void
function getAxis(axis:TiltAxis):Float
var range(default, set):Float
function poll():Void
```

- `new`: Creates the tilt over the platform's events and tilt, off until `requestAccess`.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `tilt`: The platform's tilt, whose readings those events report.
- `requestAccess`: Requests the device's motion sensor, as `ITilt.requestAccess` does.
  - `done`: Optional. Called once readings arrive.
  - `failed`: Optional. Receives why readings won't arrive: permission was refused, the page isn't secure, or the browser doesn't read an orientation.
  - returns: False, without calling either, where the tilt can't be read at all, as natively.

  A page may require permission, which is requested at the next tap. `status` follows each change: WaitingForTap while a tap is awaited, Starting until the first reading, then On. A game displays "tap to allow tilt" while the tilt waits for a tap.
- `releaseAccess`: Stops the readings, and reads 0 from then. A permission granted stays granted, so a later `requestAccess` usually starts without requesting it again.
- `status`: Gets the tilt's status: Off, WaitingForTap, Starting, On, Refused, Unavailable or NeedsHttps. Defaults to Off.
- `calibrating`: Gets a value indicating whether level is being measured.
  Level is measured once the device remains within 3 degrees for half a second: when the tilt starts, after the screen turns, and after `calibrate`. The tilt reads 0 meanwhile.
- `ready`: Gets a value indicating whether the tilt steers: `status` is On and level is measured (`calibrating` is false).
- `calibrate`: Measures level again from how the device is positioned next, as a game's "Level" button does.
- `getAxis`: Returns how far the device is tilted from level along an axis, turned with the screen.
  - `axis`: The axis: X across the screen, right positive; Y up and down it, down positive.
  - returns: -1 to 1, where `range` degrees reads 1; 0 while level is being measured, or when the tilt isn't on.
- `range`: Gets or sets how many degrees of tilt read 1. Clamped to at least 1. Defaults to 30.
- `poll`: Reads the events the last `IEvents.poll` delivered: the tilt's status and its readings. Call it once a frame.
