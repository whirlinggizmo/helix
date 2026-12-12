# WebGl2GraphicsAdapterOptions

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapterOptions.hx`](../src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapterOptions.hx), `import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapterOptions;`

Represents how `WebGl2GraphicsAdapter` creates its context.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String, ?msaaSampleCount:Int, ?preserveDrawingBuffer:Bool, ?transparent:Bool}
```

```haxe
final canvasId:String
final msaaSampleCount:Int = 1
final preserveDrawingBuffer:Bool = false
final transparent:Bool = false
```

- `canvasId`: Gets the id of the canvas whose WebGL2 context is drawn with.
- `msaaSampleCount`: Gets the number of multisampling samples a pixel requests; 1, the default, without multisampling. A count over 1 creates an antialiased context, and the browser chooses the number, nearly always 4.
- `preserveDrawingBuffer`: Gets a value indicating whether the drawing buffer is preserved after a frame is presented, so it can be read back later; false by default.
- `transparent`: Gets whether the canvas is see-through where alpha remains below 1 after drawing, displaying the page under it; false by default, the canvas opaque. Its colors aren't premultiplied by their alpha.
