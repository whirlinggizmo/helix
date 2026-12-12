# WindowFit

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/window/WindowFit.hx`](../src/helix/services/window/WindowFit.hx), `import helix.services.window.WindowFit;`

Specifies how `Window` fits its design size to the window. The design is centred in the window under each, and its scale is a whole number when `Window.integerScale` is set.

- `WindowFit.Keep`: Scaled as large as it fits whole, preserving its shape; bars occupy the rest.
- `WindowFit.KeepWidth`: Scaled as `Keep` is, then grown down and up to fill a window taller than the design, so more of the world is displayed above and below; bars beside it on a wider window.
- `WindowFit.KeepHeight`: Scaled as `Keep` is, then grown across to fill a window wider than the design, so more of the world is displayed beside it; bars above and below on a taller window.
- `WindowFit.Expand`: Scaled as `Keep` is, then grown on its short side to fill the window, so more of the world is displayed on a wider or taller window and there aren't any bars.
- `WindowFit.Cover`: Scaled as small as covers the window, preserving its shape; the design's edges past the window are cut off, and there aren't any bars.
- `WindowFit.Stretch`: Scaled to fill the window, its shape stretched to the window's.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Keep, KeepWidth): what Std.string, interpolation and trace show.
