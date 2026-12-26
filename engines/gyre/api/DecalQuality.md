# DecalQuality

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/DecalQuality.hx`](../src/helix/gyre/DecalQuality.hx), `import helix.gyre.DecalQuality;`

Specifies how decals are drawn (`GraphicsSettings.decalQuality`).

- `None`: Decals aren't drawn. The fastest.
- `Simple`: A decal darkens the surface under it toward its own color. It can't lighten one, so a decal lighter than a middle gray is visible by its `emissive` alone. Decals that overlap darken the surface together. A decal isn't laid on an animated model, or on a model whose surface shader discards or moves a vertex.
- `Full`: A decal is part of the surface under it before the lights reach it, with its own roughness and normal map. A mesh is drawn with 8 decals at most, the last in the layer's tree. A layer's decals have 64 different pictures at most, normal maps included, each drawn at 1024 by 1024 pixels at most. The slowest.
