# DomWindowAdapterOptions

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/window/dom/DomWindowAdapterOptions.hx`](../src/helix/platform/adapters/window/dom/DomWindowAdapterOptions.hx), `import helix.platform.adapters.window.dom.DomWindowAdapterOptions;`

Represents what `DomWindowAdapter` is constructed over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String, ?maxPixelRatio:Float}
```

```haxe
final canvasId:String
final maxPixelRatio:Float = 1
```

- `canvasId`: Gets the id of the canvas the application draws in: what enters fullscreen or hides, and the drawing surface.
- `maxPixelRatio`: Gets the most framebuffer pixels drawn for a CSS pixel, along each axis. The drawing buffer is the canvas's size times the device's pixel ratio, or times this when it is lower, and the browser scales it to the screen. 1 by default. 2 is sharp on a dense screen, at up to 4 times the pixels filled, and `Math.POSITIVE_INFINITY` is the device's ratio.
