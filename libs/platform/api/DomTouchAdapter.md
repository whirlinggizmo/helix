# DomTouchAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/touch/dom/DomTouchAdapter.hx`](../src/helix/platform/adapters/touch/dom/DomTouchAdapter.hx), `import helix.platform.adapters.touch.dom.DomTouchAdapter;`, implements `ITouch`

Provides `ITouch` in a browser page: fingers on the canvas, in its framebuffer pixels.

The canvas retains a finger until it lifts, so one sliding off it still arrives. While it exists the canvas's `touch-action` is `none`, so the browser doesn't use a moving finger to scroll or zoom the page, which would cancel it; one the browser uses anyway arrives as its `TouchUp`. A landing finger receives the smallest id not used by any finger down, as natively.

```haxe
function new(options:DomTouchAdapterOptions)
var available(get, never):Bool
function dispose():Void
```

- `new`: Starts listening to fingers on the canvas.
  - `options`: The events adapter its events are delivered by.
