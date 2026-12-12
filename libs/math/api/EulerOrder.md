# EulerOrder

[Back to the library](README.md)

*abstract* in [`libs/math/src/helix/math/EulerOrder.hx`](../src/helix/math/EulerOrder.hx), `import helix.math.EulerOrder;`

Specifies the order three turns around x, y and z are applied in. Each order is named as raylib, three.js and glm name it: by the product of the three rotation matrices, so the last letter's turn is applied first. Every turn is around the world's axes.

- `EulerOrder.ZYX`: Around x first, then y, then z.
- `EulerOrder.XYZ`: Around z first, then y, then x.
- `EulerOrder.YXZ`: Around z first, then x, then y.
- `EulerOrder.ZXY`: Around y first, then x, then z.
- `EulerOrder.YZX`: Around x first, then z, then y.
- `EulerOrder.XZY`: Around y first, then z, then x.
