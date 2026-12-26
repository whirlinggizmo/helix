# ShadowFilter

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/ShadowFilter.hx`](../src/helix/gyre/ShadowFilter.hx), `import helix.gyre.ShadowFilter;`

Specifies how soft the edges of the shadows are (`GraphicsSettings.shadowFilter`).

- `Hard`: The edges are as sharp as the shadow map, and its texels are visible when it is small. The fastest.
- `Soft`: The edges are blended over about 3 texels of the shadow map.
- `Softer`: The edges are blended over about 5 texels of the shadow map. The slowest.
