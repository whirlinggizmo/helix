# DomEventsAdapterOptions

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/events/dom/DomEventsAdapterOptions.hx`](../src/helix/platform/adapters/events/dom/DomEventsAdapterOptions.hx), `import helix.platform.adapters.events.dom.DomEventsAdapterOptions;`

Represents what `DomEventsAdapter` listens to.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String}
```

```haxe
final canvasId:String
```

- `canvasId`: Gets the id of the canvas the application draws in: where the pointer is read and what the WebGL context belongs to.
