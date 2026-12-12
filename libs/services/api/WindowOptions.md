# WindowOptions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/window/WindowOptions.hx`](../src/helix/services/window/WindowOptions.hx), `import helix.services.window.WindowOptions;`

Represents how `Window` starts: its design size and how it fits the window.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?designWidth:Int, ?designHeight:Int, ?fit:WindowFit, ?integerScale:Bool}
```

```haxe
final designWidth:Int = 0
final designHeight:Int = 0
final fit:WindowFit = Keep
final integerScale:Bool = false
```

- `designWidth`: Gets the design's width, in design pixels; 0, the default, when there isn't one: the window's own logical size.
- `designHeight`: Gets the design's height, in design pixels; 0, the default, when there isn't one.
- `fit`: Gets how the design fits the window. Defaults to `Keep`.
- `integerScale`: Gets whether the design is scaled by a whole number, every design pixel a square block of framebuffer pixels, all alike, for pixel art. Defaults to false.
