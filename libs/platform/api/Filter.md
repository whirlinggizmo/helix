# Filter

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Filter.hx`](../src/helix/platform/Filter.hx), `import helix.platform.Filter;`

Specifies how a texture is filtered when drawn at a size other than its own.

- `Filter.Nearest`: The nearest texel is used. It looks sharp and suits pixel art.
- `Filter.Linear`: Neighboring texels are blended, which looks smooth.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Nearest, Linear): what Std.string, interpolation and trace show.
