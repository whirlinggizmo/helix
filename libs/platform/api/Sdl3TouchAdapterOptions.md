# Sdl3TouchAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapterOptions.hx`](../src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapterOptions.hx), `import helix.platform.adapters.touch.sdl3.Sdl3TouchAdapterOptions;`

Represents what `Sdl3TouchAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
