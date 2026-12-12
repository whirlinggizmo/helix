# Wrap

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Wrap.hx`](../src/helix/platform/Wrap.hx), `import helix.platform.Wrap;`

Specifies how a texture is sampled outside the 0 to 1 range of its coordinates.

- `Wrap.Clamp`: The edge texel continues.
- `Wrap.Repeat`: The texture tiles.
- `Wrap.Mirror`: The texture tiles, every other copy mirrored.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Clamp, Repeat): what Std.string, interpolation and trace show.
