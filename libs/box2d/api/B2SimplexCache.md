# B2SimplexCache

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2SimplexCache.hx`](../src/helix/box2d/B2SimplexCache.hx), `import helix.box2d.B2SimplexCache;`

Warm starts `b2ComputeShapeDistance` with the simplex of an earlier call on the same shapes. Start with `b2_emptySimplexCache`.

```haxe
function new()
var count:Int
var indexA:Array<Int>
var indexB:Array<Int>
```

- `new`: Creates one, its fields zero.
- `count`: The number of stored simplex points.
- `indexA`: The cached indices of the simplex points on shape A, from index 0 up to `count`.
- `indexB`: The cached indices of the simplex points on shape B, from index 0 up to `count`.
