# DomEventsAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/events/dom/DomEventsAdapter.hx`](../src/helix/platform/adapters/events/dom/DomEventsAdapter.hx), `import helix.platform.adapters.events.dom.DomEventsAdapter;`, implements `IEvents`

Provides `IEvents` in a browser page.

It listens to the page's focus and visibility, the viewport's size, which the canvas follows, a lost WebGL context and files dropped on the canvas, and for the first press anywhere in the page, until it arrives. Each listener only records; `poll` delivers what was recorded since the last one, after which the window's requests complete, and the mouse's and the clipboard's whose result was known at once. The device adapters built over it (`DomKeyboardAdapter`, `DomMouseAdapter`, `DomTouchAdapter`, `DomGamepadsAdapter`, `DomTiltAdapter`) add their events to the same records.

```haxe
function new(options:DomEventsAdapterOptions)
function poll():Void
var unlocked(get, never):Bool
var events(get, never):Array<Event>
function wait(timeout:Float):Void
function dispose():Void
```

- `new`: Starts listening to the page and the canvas the application draws in.
  - `options`: The canvas's id.
  - throws `String`: The page doesn't have a canvas with that id.
