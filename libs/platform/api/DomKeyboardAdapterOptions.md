# DomKeyboardAdapterOptions

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapterOptions.hx`](../src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapterOptions.hx), `import helix.platform.adapters.keyboard.dom.DomKeyboardAdapterOptions;`

Represents what `DomKeyboardAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
