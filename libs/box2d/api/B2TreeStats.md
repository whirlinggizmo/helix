# B2TreeStats

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2TreeStats.hx`](../src/helix/box2d/B2TreeStats.hx), `import helix.box2d.B2TreeStats;`

Performance results of a dynamic tree query. Box2D populates it.

```haxe
function new()
var nodeVisits:Int
var leafVisits:Int
```

- `new`: Creates one, its fields zero.
- `nodeVisits`: Number of internal nodes visited during the query.
- `leafVisits`: Number of leaf nodes visited during the query.
