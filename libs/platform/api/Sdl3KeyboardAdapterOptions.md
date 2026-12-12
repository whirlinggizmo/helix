# Sdl3KeyboardAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapterOptions.hx`](../src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapterOptions.hx), `import helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapterOptions;`

Represents what `Sdl3KeyboardAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
