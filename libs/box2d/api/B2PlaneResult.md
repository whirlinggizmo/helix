# B2PlaneResult

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2PlaneResult.hx`](../src/helix/box2d/B2PlaneResult.hx), `import helix.box2d.B2PlaneResult;`

A collision plane `b2World_CollideMover` detects between the mover and a shape. Box2D populates it. The plane and the point are relative to the query's origin, as the mover capsule is.

```haxe
function new()
var plane:B2Plane
var point:B2Vec2
var hit:Bool
```

- `new`: Creates one, its fields zero.
- `plane`: The collision plane between the mover and a convex shape.
- `point`: The collision point on the shape.
- `hit`: Whether the collision registered a hit. When false, the plane is to be ignored.
