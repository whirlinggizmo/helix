# TextAlign

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/TextAlign.hx`](../src/helix/render/TextAlign.hx), `import helix.render.TextAlign;`

Specifies where each line of a `TextLayout` is positioned across its box.

- `TextAlign.Left`: Each line starts at the box's left edge.
- `TextAlign.Center`: Each line is centered in the box.
- `TextAlign.Right`: Each line ends at the box's right edge.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Left, Center): what Std.string, interpolation and trace show.
