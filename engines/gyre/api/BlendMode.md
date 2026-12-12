# BlendMode

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/BlendMode.hx`](../src/helix/gyre/BlendMode.hx), `import helix.gyre.BlendMode;`

Specifies how a surface's color is combined with what's drawn behind it.

- `Opaque`: What's behind the surface is covered. The surface's alpha is ignored.
- `Alpha`: The surface is mixed with what's behind it by its alpha.
- `Add`: The surface's color, scaled by its alpha, is added to what's behind it, so that crossing surfaces glow.
