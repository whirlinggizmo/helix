# B2SegmentDistanceResult

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2SegmentDistanceResult.hx`](../src/helix/box2d/B2SegmentDistanceResult.hx), `import helix.box2d.B2SegmentDistanceResult;`

The result of computing the distance between two line segments. Box2D populates it.

```haxe
function new()
var closest1:B2Vec2
var closest2:B2Vec2
var fraction1:Float
var fraction2:Float
var distanceSquared:Float
```

- `new`: Creates one, its fields zero.
- `closest1`: The closest point on the first segment.
- `closest2`: The closest point on the second segment.
- `fraction1`: The barycentric coordinate on the first segment.
- `fraction2`: The barycentric coordinate on the second segment.
- `distanceSquared`: The squared distance between the closest points.
