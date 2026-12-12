# B2Manifold

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Manifold.hx`](../src/helix/box2d/B2Manifold.hx), `import helix.box2d.B2Manifold;`

Describes the contact points between two colliding shapes. Box2D uses speculative collision, so some points may be separated. Box2D populates it.

```haxe
function new()
var normal:B2Vec2
var rollingImpulse:Float
var points:Array<B2ManifoldPoint>
var pointCount:Int
```

- `new`: Creates one, its fields zero.
- `normal`: The unit normal in the world, pointing from shape A to shape B.
- `rollingImpulse`: The angular impulse applied for rolling resistance, in newton-meter-seconds.
- `points`: The manifold points, from index 0 up to `pointCount`. A manifold in 2D has at most two.
- `pointCount`: The number of manifold points: 0, 1 or 2.
