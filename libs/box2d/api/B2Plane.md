# B2Plane

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Plane.hx`](../src/helix/box2d/B2Plane.hx), `import helix.box2d.B2Plane;`

A plane in 2D, the set of points where `dot(normal, point) - offset` is zero. That value is a point's signed separation from the plane.

```haxe
function new(?normal:B2Vec2, ?offset:Float = 0.)
var normal:B2Vec2
var offset:Float
```

- `new`: Creates one, as C's initializer lists its fields.
  - `normal`: Optional. The unit normal. A zero vector when omitted.
  - `offset`: Optional. The offset. Zero when omitted.
- `normal`: The unit normal of the plane.
- `offset`: The plane's offset from the origin along the normal, in length units.
