# CastShadowType

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/CastShadowType.hx`](../src/helix/gyre/CastShadowType.hx), `import helix.gyre.CastShadowType;`

Specifies the shadow a model casts from the lights that cast shadows (`Model3d.castShadowType`).

- `None`: The model doesn't cast a shadow.
- `Blob`: The model casts the shadow of a ball stretched to its size, whatever its shape and its pose. It is faster than `Mesh` for a crowd of characters.
- `Mesh`: The model casts the shadow of its meshes, in its pose.
