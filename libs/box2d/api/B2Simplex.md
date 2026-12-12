# B2Simplex

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Simplex.hx`](../src/helix/box2d/B2Simplex.hx), `import helix.box2d.B2Simplex;`

A simplex from the GJK distance algorithm, for debugging. Box2D populates it when `b2ComputeShapeDistance` is provided an array of them.

```haxe
function new()
var v1:B2SimplexVertex
var v2:B2SimplexVertex
var v3:B2SimplexVertex
var count:Int
```

- `new`: Creates one, its fields zero.
- `v1`: The first vertex.
- `v2`: The second vertex. Valid when `count` is at least 2.
- `v3`: The third vertex. Valid when `count` is 3.
- `count`: The number of valid vertices, 1 to 3.
