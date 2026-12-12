# FontsOptions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/fonts/FontsOptions.hx`](../src/helix/services/fonts/FontsOptions.hx), `import helix.services.fonts.FontsOptions;`

Represents how `Fonts` creates a font's atlas.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?padding:Int, ?packing:FontPacking}
```

```haxe
final padding:Int = 1
final packing:FontPacking = Skyline
```

- `padding`: Gets the empty texels around each glyph on the atlas, so sampling one doesn't reach its neighbour. Defaults to 1.
- `packing`: Gets how glyphs are placed on the atlas. Defaults to `Skyline`.
