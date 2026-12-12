# B2RayResult

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2RayResult.hx`](../src/helix/box2d/B2RayResult.hx), `import helix.box2d.B2RayResult;`

The result of `b2World_CastRayClosest`. Box2D populates it. If the ray starts overlapping a shape, the fraction and normal are zero and the point is an arbitrary point in the overlap.

```haxe
function new()
var shapeId:B2ShapeId
var point:B2Pos
var normal:B2Vec2
var fraction:Float
var nodeVisits:Int
var leafVisits:Int
var hit:Bool
```

- `new`: Creates one, its fields zero.
- `shapeId`: The shape hit.
- `point`: The point of contact, on the surface of the hit shape.
- `normal`: The unit normal vector at the point of contact.
- `fraction`: The fraction of the input ray.
- `nodeVisits`: The number of BVH nodes visited. Diagnostic.
- `leafVisits`: The number of BVH leaves visited. Diagnostic.
- `hit`: Whether the ray hit a shape. While false, the other fields are invalid.
