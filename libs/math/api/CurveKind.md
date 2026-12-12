# CurveKind

[Back to the library](README.md)

*enum* in [`libs/math/src/helix/math/CurveKind.hx`](../src/helix/math/CurveKind.hx), `import helix.math.CurveKind;`

Specifies how a `Curve` passes its points.

- `Through`: Through each point, smoothly: a centripetal Catmull-Rom spline.
- `Bezier`: Near its control points: cubic Bézier pieces.
- `Polyline`: Straight from point to point.
