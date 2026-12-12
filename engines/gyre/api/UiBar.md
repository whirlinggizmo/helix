# UiBar

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiBar.hx`](../src/helix/gyre/UiBar.hx), `import helix.gyre.UiBar;`, extends `UiNode`

Represents a bar filled from its left to a fraction of its width: experience, health, loading.

```haxe
function new()
var value(default, set):Float
var color:Int
var backgroundColor:Int
```

- `new`: Creates an empty bar.
- `value`: Gets or sets how full the bar is, from 0 to 1, clamped. 0 by default.
- `color`: Gets or sets the filled part's color, `0xAARRGGBB`. White by default.
- `backgroundColor`: Gets or sets the empty part's color, `0xAARRGGBB`. A transparent black by default.
