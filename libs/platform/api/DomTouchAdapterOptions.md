# DomTouchAdapterOptions

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/touch/dom/DomTouchAdapterOptions.hx`](../src/helix/platform/adapters/touch/dom/DomTouchAdapterOptions.hx), `import helix.platform.adapters.touch.dom.DomTouchAdapterOptions;`

Represents what `DomTouchAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.
