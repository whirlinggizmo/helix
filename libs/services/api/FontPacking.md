# FontPacking

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/fonts/FontPacking.hx`](../src/helix/services/fonts/FontPacking.hx), `import helix.services.fonts.FontPacking;`

Specifies how `Fonts.load` places glyphs on the atlas.

- `FontPacking.Rows`: In rows, in the order requested, each row a line's height.
- `FontPacking.Skyline`: As tightly as a skyline packs them, tallest first (helix-math's `RectanglePacker`).

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Rows, Skyline): what Std.string, interpolation and trace show.
