# B2QueryFilter

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2QueryFilter.hx`](../src/helix/box2d/B2QueryFilter.hx), `import helix.box2d.B2QueryFilter;`

Decides which shapes a query detects, such as a ray cast. A projectile's ray might detect players and the static environment but not debris.

```haxe
function new()
var categoryBits:haxe.Int64
var maskBits:haxe.Int64
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultQueryFilter()` returns. The structs it contains are created with it.
- `categoryBits`: The categories of the query, usually one bit. Defaults to 1.
- `maskBits`: The shape categories the query detects. Defaults to all bits.
