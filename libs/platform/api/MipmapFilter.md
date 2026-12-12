# MipmapFilter

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/MipmapFilter.hx`](../src/helix/platform/MipmapFilter.hx), `import helix.platform.MipmapFilter;`

Specifies how a texture's mipmaps are sampled when it is drawn smaller than its size.

A texture without mipmaps reads its top level whatever this is.

- `MipmapFilter.None`: The mipmaps aren't read: the top level alone, filtered as the sampling's filter specifies.
- `MipmapFilter.Nearest`: The mipmap nearest the drawn size, filtered as the sampling's filter specifies.
- `MipmapFilter.Linear`: The two mipmaps nearest the drawn size, each filtered as the sampling's filter specifies, blended, so a texture shrinks without shimmering or a seam between levels.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (None, Nearest): what Std.string, interpolation and trace show.
