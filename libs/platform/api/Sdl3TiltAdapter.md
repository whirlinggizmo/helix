# Sdl3TiltAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapter.hx`](../src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapter.hx), `import helix.platform.adapters.tilt.sdl3.Sdl3TiltAdapter;`, implements `ITilt`

Provides `ITilt` on SDL3, natively. Motion sensors aren't read yet, so the tilt is unavailable on every target.

```haxe
function new(options:Sdl3TiltAdapterOptions)
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
function dispose():Void
```

- `new`: Creates the tilt.
  - `options`: The events adapter its events are delivered by.
- `requestAccess`: Returns false, without calling either callback, and reports `Unavailable` at the next poll: motion sensors aren't read.
- `releaseAccess`: Doesn't do anything: sensors aren't read.
- `dispose`: Doesn't do anything: sensors aren't read.
