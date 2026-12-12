# B2ChainSegment

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ChainSegment.hx`](../src/helix/box2d/B2ChainSegment.hx), `import helix.box2d.B2ChainSegment;`

A line segment of a chain, with one-sided collision. It has a ghost vertex at each end.

```haxe
function new()
var ghost1:B2Vec2
var segment:B2Segment
var ghost2:B2Vec2
var chainId:Int
```

- `new`: Creates one, its fields zero.
- `ghost1`: The ghost vertex before the segment.
- `segment`: The line segment.
- `ghost2`: The ghost vertex after the segment.
- `chainId`: Box2D's index of the chain that owns the segment. Opaque to an application.
