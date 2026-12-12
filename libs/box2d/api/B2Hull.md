# B2Hull

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Hull.hx`](../src/helix/box2d/B2Hull.hx), `import helix.box2d.B2Hull;`

A convex hull of points, created by `b2ComputeHull`.

```haxe
function new()
var points:Array<B2Vec2>
var count:Int
```

- `new`: Creates one, its fields zero.
- `points`: The points of the hull, from index 0 up to `count`.
- `count`: The number of points.
