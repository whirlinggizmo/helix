# Sdl3MouseAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapterOptions.hx`](../src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapterOptions.hx), `import helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapterOptions;`

Represents what `Sdl3MouseAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
