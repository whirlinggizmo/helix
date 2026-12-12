# B2MassData

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2MassData.hx`](../src/helix/box2d/B2MassData.hx), `import helix.box2d.B2MassData;`

This contains the mass data computed for a shape.

```haxe
function new(?mass:Float = 0., ?center:B2Vec2, ?rotationalInertia:Float = 0.)
var mass:Float
var center:B2Vec2
var rotationalInertia:Float
```

- `new`: Creates one, as C's initializer lists its fields.
  - `mass`: Optional. The mass of the shape, usually in kilograms.
  - `center`: Optional. The position of the shape's centroid relative to the shape's origin.
  - `rotationalInertia`: Optional. The rotational inertia of the shape about the shape center.
- `mass`: The mass of the shape, usually in kilograms.
- `center`: The position of the shape's centroid relative to the shape's origin.
- `rotationalInertia`: The rotational inertia of the shape about the shape center.
