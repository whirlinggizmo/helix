# B2LocalManifoldPoint

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2LocalManifoldPoint.hx`](../src/helix/box2d/B2LocalManifoldPoint.hx), `import helix.box2d.B2LocalManifoldPoint;`

One contact point of a local manifold, in the frame of shape A. Box2D populates it.

```haxe
function new()
var point:B2Vec2
var separation:Float
var id:Int
```

- `new`: Creates one, its fields zero.
- `point`: The contact point in frame A.
- `separation`: The separation of the contact point, in length units. Negative when the shapes penetrate.
- `id`: Identifies the contact point between the two shapes.
