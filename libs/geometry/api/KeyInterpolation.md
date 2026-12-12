# KeyInterpolation

[Back to the library](README.md)

*enum* in [`libs/geometry/src/helix/geometry/KeyInterpolation.hx`](../src/helix/geometry/KeyInterpolation.hx), `import helix.geometry.KeyInterpolation;`

Specifies how an animation's track proceeds from one key to the next.

- `Step`: Retains each key until the next.
- `Linear`: Moves straight between keys; a rotation along the shorter arc (slerp).
- `CubicSpline`: Along a cubic curve through the keys, by each key's in and out tangents (glTF's CUBICSPLINE); a rotation normalized after.
