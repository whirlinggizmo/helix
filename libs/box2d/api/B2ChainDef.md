# B2ChainDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ChainDef.hx`](../src/helix/box2d/B2ChainDef.hx), `import helix.box2d.B2ChainDef;`

Everything required to create a chain of line segments with `b2CreateChain`. A chain is one-sided, without mass, so use it on static bodies. It has a counter-clockwise winding, where the normal points right of the segment direction. It collides on one side, its front, which is to the right looking from each point to the next: points listed from right to left produce ground whose top is up. It's either a loop or open, and an open chain requires a ghost point at each end, as `b2CreateChain` refuses an open chain whose ghost points remain at their defaults. The distance between two points must exceed `B2_LINEAR_SLOP`, and the chain must not intersect itself. Use chains only when you understand these limits.

```haxe
function new()
var userData:Dynamic
var points:Array<B2Vec2>
var pointCount:Int
var ghost1:B2Vec2
var ghost2:B2Vec2
var materials:Array<B2SurfaceMaterial>
var materialCount:Int
var filter:B2Filter
var isLoop:Bool
var enableSensorEvents:Bool
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultChainDef()` returns. The structs it contains are created with it.
- `userData`: Any Haxe value the application stores with the chain, returned as set. Defaults to null.
- `points`: The chain's points, read from index 0 up to `pointCount`. Each consecutive pair is a segment, and for a loop the last and first point are a segment too. Box2D copies them. Defaults to an empty array.
- `pointCount`: The number of points to use. At least 2 for an open chain and at least 3 for a loop. Defaults to 0.
- `ghost1`: The leading ghost point of an open chain. Its distance from the first point must exceed `B2_LINEAR_SLOP`. Ignored for a loop. Defaults to a point at infinity, which is not valid until it's set.
- `ghost2`: The trailing ghost point of an open chain. Its distance from the last point must exceed `B2_LINEAR_SLOP`. Ignored for a loop. Defaults to a point at infinity, which is not valid until it's set.
- `materials`: One material for the whole chain, or one for each segment, read from index 0 up to `materialCount`. Box2D copies them. Defaults to one material with a friction of 0.6.
- `materialCount`: The number of materials to use. Must be 1 or the segment count, which is `pointCount` for a loop and one less for an open chain. Defaults to 1.
- `filter`: Which shapes the chain collides with, and which queries detect it. Defaults to category 1, colliding with all categories, in group 0.
- `isLoop`: Whether the chain is closed by joining the last point to the first. Defaults to false.
- `enableSensorEvents`: Whether sensors detect the chain. Defaults to false.
