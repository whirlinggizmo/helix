# Sdl3GamepadsAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapterOptions.hx`](../src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapterOptions.hx), `import helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapterOptions;`

Represents what `Sdl3GamepadsAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
