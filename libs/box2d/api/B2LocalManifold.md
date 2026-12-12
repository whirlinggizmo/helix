# B2LocalManifold

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2LocalManifold.hx`](../src/helix/box2d/B2LocalManifold.hx), `import helix.box2d.B2LocalManifold;`

Describes the contact points between two shapes in local coordinates, the frame of shape A. Box2D populates it.

```haxe
function new()
var normal:B2Vec2
var points:Array<B2LocalManifoldPoint>
var pointCount:Int
```

- `new`: Creates one, its fields zero.
- `normal`: The unit normal in frame A, pointing from shape A to shape B.
- `points`: The manifold points, from index 0 up to `pointCount`. A manifold in 2D has at most two.
- `pointCount`: The number of manifold points: 0, 1 or 2.
