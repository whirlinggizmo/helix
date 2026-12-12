# B2SimplexVertex

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2SimplexVertex.hx`](../src/helix/box2d/B2SimplexVertex.hx), `import helix.box2d.B2SimplexVertex;`

A vertex of the simplex of the GJK distance algorithm, for debugging. Box2D populates it.

```haxe
function new()
var wA:B2Vec2
var wB:B2Vec2
var w:B2Vec2
var a:Float
var indexA:Int
var indexB:Int
```

- `new`: Creates one, its fields zero.
- `wA`: The support point in proxy A.
- `wB`: The support point in proxy B.
- `w`: The difference `wB - wA`.
- `a`: The barycentric coordinate of the closest point.
- `indexA`: The index of `wA` in proxy A's points.
- `indexB`: The index of `wB` in proxy B's points.
