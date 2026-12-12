# DomTiltAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/tilt/dom/DomTiltAdapter.hx`](../src/helix/platform/adapters/tilt/dom/DomTiltAdapter.hx), `import helix.platform.adapters.tilt.dom.DomTiltAdapter;`, implements `ITilt`

Provides `ITilt` in a browser page: the device's orientation (deviceorientation), requested at the next tap where the browser requires permission (iOS, and Chrome on Android).

```haxe
function new(options:DomTiltAdapterOptions)
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
function dispose():Void
```

- `new`: Creates the tilt, off until `requestAccess`.
  - `options`: The events adapter its events are delivered by.
- `requestAccess`: Requests the device's orientation.
  Where the browser requests permission (iOS, and Chrome on Android), permission is requested at the next tap, which displays the browser's prompt. A page that isn't secure doesn't receive any readings (NeedsHttps). Once the browser doesn't require permission, or has granted it, the status is Starting until the first reading. A second and a half without a reading, counted from when the page has its focus, is reported unavailable without calling `failed`, and the adapter continues listening, as a phone's sensor may start late.
- `releaseAccess`: Stops the readings and any request still waiting for a tap.
