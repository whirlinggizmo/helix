# DomWindowAdapterOptions

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/window/dom/DomWindowAdapterOptions.hx`](../src/helix/platform/adapters/window/dom/DomWindowAdapterOptions.hx), `import helix.platform.adapters.window.dom.DomWindowAdapterOptions;`

Represents what `DomWindowAdapter` is constructed over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String, ?highDpi:Bool}
```

```haxe
final canvasId:String
final highDpi:Bool = false
```

- `canvasId`: Gets the id of the canvas the application draws in: what enters fullscreen or hides, and the drawing surface.
- `highDpi`: Gets whether the drawing buffer is the canvas's size times the device's pixel ratio, sharp on a dense screen at the ratio squared in pixels filled, or the canvas's logical size, one framebuffer pixel a CSS pixel, which the browser scales to the screen. False until set.
