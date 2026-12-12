# Sdl3TouchAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapter.hx`](../src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapter.hx), `import helix.platform.adapters.touch.sdl3.Sdl3TouchAdapter;`, implements `ITouch`

Provides `ITouch` on SDL3, natively: fingers on the window, in framebuffer pixels, each numbered by its place among the fingers down. A touch SDL cancels arrives as its `TouchUp`.

```haxe
function new(options:Sdl3TouchAdapterOptions)
var available(get, never):Bool
function dispose():Void
```

- `new`: Enables SDL's finger events.
  - `options`: The events adapter its events are delivered by.
