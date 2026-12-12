# Sdl3TiltAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapterOptions.hx`](../src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapterOptions.hx), `import helix.platform.adapters.tilt.sdl3.Sdl3TiltAdapterOptions;`

Represents what `Sdl3TiltAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
